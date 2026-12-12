require "test_helper"

class NextRoundRotationPlannerTest < ActiveSupport::TestCase
  # 周回境界をまたぐ連続休み試合数の上限（テンプレート内にもともとある最大連続休み以下）
  BOUNDARY_REST_LIMITS = { 4 => 0, 5 => 3, 6 => 2, 7 => 4, 8 => 3 }.freeze
  # 周の中の連続休み試合数の上限（テンプレートの最大連続休み）
  REST_RUN_LIMITS = { 4 => 0, 5 => 3, 6 => 2, 7 => 4, 8 => 5 }.freeze

  RotationTemplateCatalog.supported_counts.each do |player_count|
    test "#{player_count}人: 誰と組むかの順番が3周にわたって一致する" do
      rounds = three_rounds(player_count)

      assert_equal 1, rounds.map { |round| pairings_by_set(round, player_count) }.uniq.size
    end

    test "#{player_count}人: 試合数を前周から維持し、配信台回数の合計の偏りが1以下" do
      rounds = three_rounds(player_count)
      players = rounds.first.flatten.uniq

      rounds.each_cons(2) do |previous, planned|
        assert_equal previous.size, planned.size
        assert_equal match_counts(previous), match_counts(planned)
      end
      totals = players.map { |player| rounds.flatten(1).count { |row| row.first == player } }
      assert_operator totals.max - totals.min, :<=, 1
    end

    test "#{player_count}人: 周回境界をまたぐ連続休みと周の中の連続休みが上限を超えない" do
      rounds = three_rounds(player_count)

      rounds.each_cons(2) do |previous, planned|
        assert_operator boundary_rest(previous, planned), :<=, BOUNDARY_REST_LIMITS.fetch(player_count)
        assert_operator longest_rest_run(planned), :<=, REST_RUN_LIMITS.fetch(player_count)
      end
    end
  end

  test "4人: どのセットでも全員が1回ずつ配信台に座り、座る順番は前周と変わる" do
    rounds = three_rounds(4)
    orders = rounds.map { |round| round.each_slice(4).map { |set| set.map(&:first) } }

    orders.flatten(1).each { |order| assert_equal 4, order.uniq.size }
    orders.each_cons(2) { |previous, planned| assert_not_equal previous, planned }
  end

  [ 5, 7 ].each do |player_count|
    test "#{player_count}人: セットごとの休みプレイヤーが3周にわたって一致する" do
      rounds = three_rounds(player_count)

      assert set_resters(rounds.first, player_count).all? { |resters| resters.size == 1 }
      assert_equal 1, rounds.map { |round| set_resters(round, player_count) }.uniq.size
    end
  end

  [ 5, 6, 8 ].each do |player_count|
    test "#{player_count}人: 2周目の配信パターンが1周目と重複しない" do
      previous = first_round(player_count)
      planned = plan(previous, [ previous ])

      assert_empty streaming_keys(previous) & streaming_keys(planned)
    end
  end

  [ 6, 8 ].each do |player_count|
    test "#{player_count}人: セット内で当たる順番が前周と変わる" do
      previous = first_round(player_count)
      planned = plan(previous, [ previous ])

      assert_not_equal matchup_keys(previous), matchup_keys(planned)
    end
  end

  test "プレイヤーの値をそのまま返す（User でも ID でもよい）" do
    previous = first_round(5).map { |row| row.map { |id| "user-#{id}" } }
    planned = plan(previous, [ previous ])

    assert_equal previous.flatten.uniq.sort, planned.flatten.uniq.sort
  end

  test "対応外の人数では nil を返す" do
    previous = [ [ 1, 2, 3, 4 ], [ 5, 6, 7, 8 ], [ 9, 1, 2, 3 ] ]

    assert_nil NextRoundRotationPlanner.new(previous_matches: previous, history_rounds: [ previous ]).plan
  end

  test "前周の試合数がテンプレートと異なる場合は nil を返す" do
    previous = first_round(4).first(3)

    assert_nil NextRoundRotationPlanner.new(previous_matches: previous, history_rounds: [ previous ]).plan
  end

  test "前周のセット別休みが崩れている場合は nil を返す" do
    previous = first_round(5)
    previous[0], previous[3] = previous[3], previous[0]

    assert_nil NextRoundRotationPlanner.new(previous_matches: previous, history_rounds: [ previous ]).plan
  end

  private

  def rng
    @rng ||= Random.new(20260906)
  end

  def first_round(player_count)
    players = (1..player_count).to_a.shuffle(random: rng)
    to_rows(RotationGenerator.new(players).generate)
  end

  def plan(previous, history)
    planned = NextRoundRotationPlanner.new(
      previous_matches: previous,
      history_rounds: history,
      random: rng
    ).plan
    assert_not_nil planned
    to_rows(planned)
  end

  def to_rows(match_data_list)
    match_data_list.sort_by { |data| data[:match_index] }.map { |data| data.values_at(*RotationGenerator::MATCH_PLAYER_KEYS) }
  end

  def three_rounds(player_count)
    rounds = [ first_round(player_count) ]
    2.times { rounds << plan(rounds.last, rounds) }
    rounds
  end

  # プレイヤー => 試合数
  def match_counts(rows)
    rows.flatten.tally
  end

  # セットごとのペア（5人はセット内でペアが変わるので、試合ごとのペアの並び）
  def pairings_by_set(rows, player_count)
    rows.each_slice(RotationTemplateCatalog.matches_per_set(player_count)).map do |set|
      pairings = set.map { |row| [ row[0, 2].sort, row[2, 2].sort ].sort }
      player_count == 5 ? pairings : pairings.flatten(1).uniq.sort
    end
  end

  def longest_rest_run(rows)
    rows.flatten.uniq.map do |player|
      rows.map { |row| row.include?(player) ? "o" : "x" }.join.scan(/x+/).map(&:size).max || 0
    end.max
  end

  def set_resters(rows, player_count)
    players = rows.flatten.uniq
    rows.each_slice(RotationTemplateCatalog.matches_per_set(player_count)).map { |set| (players - set.flatten).sort }
  end

  def boundary_rest(previous, planned)
    previous.flatten.uniq.map do |player|
      previous.reverse.take_while { |row| !row.include?(player) }.size +
        planned.take_while { |row| !row.include?(player) }.size
    end.max
  end

  def matchup_keys(rows)
    rows.map { |row| [ row[0, 2].sort, row[2, 2].sort ].sort }
  end

  def streaming_keys(rows)
    rows.map { |row| [ row[0], row[1], row[2, 2].sort ] }
  end
end
