class MakeRotationMatchLinksUnique < ActiveRecord::Migration[8.1]
  # 1 つの試合枠（rotation_match）に試合（match）は 1 つだけ。
  # 結果の登録が立て続けに 2 回届いて試合が 2 つできたことがある（#462）ので、データベースでも弾く
  def change
    remove_index :matches, :rotation_match_id
    add_index :matches, :rotation_match_id, unique: true

    remove_index :rotation_matches, :match_id
    add_index :rotation_matches, :match_id, unique: true
  end
end
