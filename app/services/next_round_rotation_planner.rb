# 次周（2周目以降）のローテーション表を組む。
#
# 前周の「どのセットで誰と組むか」（5人は各試合のペア）とセット単位の休みをそのまま引き継ぎ、
# セット内で当たる順番（ペアが固定のセットのみ）と配信台に座る人を選び直す。
# 候補を SAMPLE_SIZE 通り作り、以下の優先順でスコアが最小になるものを採用する。同点の候補からはランダムに選ぶ。
#   1. 周回境界をまたぐ連続休み試合数（前周末尾の休み + 次周先頭の休み）の最大値
#   2. 次周の中の連続休み試合数の最大値
#   3. 配信台回数の偏り（同イベントの過去周との合計の最大 - 最小）
#   4. 同イベントの過去周と同一の配信パターン（配信者 + パートナー + 相手ペア）の数
#   5. 同じプレイヤーが続けて配信台に座る回数（前周の最後の試合からの続きも含む）
#   6. 同イベントの過去周と同じ試合位置に、同じ配信者・同じ対戦カードが来る数
#
# previous_matches と history_rounds の各周の要素は [team1_player1, team1_player2, team2_player1, team2_player2]
# のプレイヤー配列（match_index 順。値は User でも ID でもよい）。history_rounds には前周を含める。
# 前周が想定構造でない場合、plan は nil を返す。
class NextRoundRotationPlanner
  SAMPLE_SIZE = 1000

  def initialize(previous_matches:, history_rounds:, random: Random.new)
    @previous_matches = previous_matches
    @history_rounds = history_rounds
    @random = random
  end

  # RotationGenerator#generate と同形式の Hash 配列を返す
  def plan
    return nil unless plannable?

    best = nil
    best_score = nil
    ties = 0

    SAMPLE_SIZE.times do
      matches = build_round
      score = score_for(matches)
      comparison = best_score ? (score <=> best_score) : -1

      if comparison.negative?
        best = matches
        best_score = score
        ties = 1
      elsif comparison.zero?
        ties += 1
        best = matches if random.rand < 1.0 / ties
      end
    end

    to_match_data(best)
  end

  private

  attr_reader :previous_matches, :history_rounds, :random

  def players
    @players ||= previous_matches.flatten.uniq
  end

  def player_count
    players.size
  end

  # ---- 前周の構造 ----

  def previous_sets
    @previous_sets ||= previous_matches.each_slice(RotationTemplateCatalog.matches_per_set(player_count)).to_a
  end

  # 前周の各セットで全休したプレイヤー
  def previous_set_resters
    @previous_set_resters ||= previous_sets.map { |set| players - set.flatten }
  end

  # テンプレートがセット単位の休みを持つ人数（5人・7人）か
  def set_level_rest?
    template_sets = RotationTemplateCatalog.fetch(player_count).each_slice(RotationTemplateCatalog.matches_per_set(player_count))
    template_sets.all? { |set| ((0...player_count).to_a - set.flatten).size == 1 }
  end

  def plannable?
    return false unless RotationTemplateCatalog.supported_counts.include?(player_count)
    return false unless previous_matches.size == RotationTemplateCatalog.fetch(player_count).size
    return false unless previous_matches.all? { |match| match.uniq.size == 4 }
    return true unless set_level_rest?

    previous_set_resters.all? { |resters| resters.size == 1 } && previous_set_resters.flatten.uniq.size == player_count
  end

  # セット内で各プレイヤーのパートナーが 1 人に決まっているか（5人以外）
  def pair_fixed?(set)
    partners = Hash.new { |hash, player| hash[player] = [] }
    set.each do |match|
      [ match[0, 2], match[2, 2] ].each do |a, b|
        partners[a] << b
        partners[b] << a
      end
    end
    partners.values.all? { |list| list.uniq.size == 1 }
  end

  # ---- 候補の構築 ----

  # セットの並びとペアは前周のまま。ペアが固定のセットは試合順を入れ替え、配信台に座る人を 1 試合ずつ選ぶ
  def build_round
    stream_counts = history_stream_counts.dup
    last_streamer = previous_matches.last.first
    balance_first = random.rand < 0.5
    matches = []

    previous_sets.each do |set|
      ordered = pair_fixed?(set) ? set.shuffle(random: random) : set
      ordered.each do |match|
        arranged = choose_streamer(match, matches.size, stream_counts, last_streamer, balance_first)
        stream_counts[arranged.first] += 1
        last_streamer = arranged.first
        matches << arranged
      end
    end

    matches
  end

  # 配信台の回数が少ない人・過去に同じ配信パターンがない人 → 直前に座っていない人 → 同じ位置で座っていない人、の順で選ぶ。
  # 回数とパターンのどちらを先に見るかは候補ごとに変える（片方だけだと、もう片方を満たす並びを見つけにくい）
  def choose_streamer(match, index, stream_counts, last_streamer, balance_first)
    streamer_candidates(match).min_by do |candidate|
      streamer = candidate.first
      balance = stream_counts[streamer]
      duplicates = history_streaming_counts[streaming_key(candidate)]
      [
        *(balance_first ? [ balance, duplicates ] : [ duplicates, balance ]),
        streamer == last_streamer ? 1 : 0,
        history_streamers_at(index).count(streamer),
        random.rand
      ]
    end
  end

  # 4 人それぞれを配信台（team1 の 1 人目）にした並び。ペアと相手チームの並びは変えない
  def streamer_candidates(match)
    team1 = match[0, 2]
    team2 = match[2, 2]
    [ team1 + team2, team1.reverse + team2, team2 + team1, team2.reverse + team1 ]
  end

  # ---- スコアリング ----

  def score_for(matches)
    [
      boundary_rest_score(matches),
      longest_rest_run(matches),
      stream_count_spread(matches),
      streaming_duplicates(matches),
      consecutive_streamers(matches),
      position_repeats(matches)
    ]
  end

  def boundary_rest_score(matches)
    players.map { |player| trailing_rests.fetch(player) + leading_rests(matches, player) }.max
  end

  def trailing_rests
    @trailing_rests ||= players.to_h do |player|
      [ player, previous_matches.reverse.take_while { |match| !match.include?(player) }.size ]
    end
  end

  def leading_rests(matches, player)
    matches.take_while { |match| !match.include?(player) }.size
  end

  def longest_rest_run(matches)
    players.map do |player|
      matches.chunk_while { |a, b| !a.include?(player) && !b.include?(player) }
             .select { |run| !run.first.include?(player) }
             .map(&:size).max || 0
    end.max
  end

  def stream_count_spread(matches)
    counts = history_stream_counts.dup
    matches.each { |match| counts[match.first] += 1 }
    totals = players.map { |player| counts[player] }
    totals.max - totals.min
  end

  def streaming_duplicates(matches)
    matches.sum { |match| history_streaming_counts[streaming_key(match)] }
  end

  def consecutive_streamers(matches)
    streamers = [ previous_matches.last.first ] + matches.map(&:first)
    streamers.each_cons(2).count { |a, b| a == b }
  end

  def position_repeats(matches)
    matches.each_with_index.sum do |match, index|
      history_streamers_at(index).count(match.first) + history_matchups_at(index).count(matchup_key(match))
    end
  end

  # ---- 過去周の集計（今回の参加プレイヤーのみで構成される試合が対象） ----

  def comparable_history_rounds
    @comparable_history_rounds ||= history_rounds.map do |round|
      round.map { |match| match if (match - players).empty? }
    end
  end

  def history_matches
    @history_matches ||= comparable_history_rounds.flatten(1).compact
  end

  def history_stream_counts
    @history_stream_counts ||= history_matches.each_with_object(Hash.new(0)) { |match, counts| counts[match.first] += 1 }
  end

  def history_streaming_counts
    @history_streaming_counts ||= history_matches.each_with_object(Hash.new(0)) do |match, counts|
      counts[streaming_key(match)] += 1
    end
  end

  def history_streamers_at(index)
    @history_streamers_at ||= {}
    @history_streamers_at[index] ||= comparable_history_rounds.filter_map { |round| round[index]&.first }
  end

  def history_matchups_at(index)
    @history_matchups_at ||= {}
    @history_matchups_at[index] ||= comparable_history_rounds.filter_map { |round| round[index] && matchup_key(round[index]) }
  end

  # ペア × 相手ペア（チームの左右・席順は区別しない）
  def matchup_key(match)
    Set[match[0, 2].to_set, match[2, 2].to_set]
  end

  # 配信者 + パートナー + 相手ペア
  def streaming_key(match)
    [ match[0], match[1], match[2, 2].to_set ]
  end

  # ---- 出力 ----

  def to_match_data(matches)
    matches.each_with_index.map do |match, match_index|
      { match_index: match_index }.merge(RotationGenerator::MATCH_PLAYER_KEYS.zip(match).to_h)
    end
  end
end
