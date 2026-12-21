# Dangerously 風 ミニマル・ポップ R&B 伴奏（ドラム＋ベース）オリジナル編曲
# 使い方: Sonic Pi で Run。下の `section` を書き換えて再 Run すると、
# 次の小節頭から切り替わります（:stop で停止）。
#
# BPM・キー・コード進行は仮設定です。原曲を確認して下の設定を調整してください。
#
# 【編曲の意図】
# 学園祭で生徒が歌う際の伴奏。ボーカルを主役にするため、
#  - 音数を絞り、リズムを一定に保つ（歌い出し・音程を取りやすくする）
#  - 低音は丸いサイン波で控えめにし、体育館の反響で濁らないようにする
#  - 盛り上げは「サビで音を足す」ことだけで表現する（Aメロとの差をつける）
# 原曲のフレーズは写さず、ジャンルの典型的なグルーヴによるオリジナル編曲。

use_bpm 100         # ミッドテンポ。歌いやすさ優先で遅めに設定

key = :Ab3          # 歌のキーに合わせて変更
section = :verse    # :intro / :verse / :chorus / :outro / :stop

# 仮のコード進行（4小節ループ、各1小節）。keyからの半音オフセットでルート音を指定
# 意図: ベースはルート音のみを担当し、和音の色付けはしない（歌の邪魔をしない）
prog = [0, -4, -2, -7]   # I, V(下), vi, IV(下) 相当の半音オフセット例
#   ※ 実際のコードに合わせて変更してください

# 小節番号からその小節のベースのルート音を返す（進行は4小節で循環）
define :bass_note do |bar|
  key + prog[bar % prog.size]
end

# ---- ドラム ----
# 1周 = 1小節(4拍)。bassループはこのループに sync して小節頭を揃える
live_loop :drums do
  stop if section == :stop
  case section
  when :intro
    # イントロ: ハイハットを4分で軽く刻むだけ。歌い手がテンポを掴むためのカウント代わり
    8.times do |i|
      sample :drum_cymbal_closed, amp: 0.3 if i.even?
      sleep 0.5
    end
  when :verse, :chorus, :outro
    chorus = (section == :chorus)
    # 1小節 = 4拍。8分刻みのハイハット、2・4拍にスネア
    8.times do |i|
      # ハイハット: 表拍を強く・裏拍を弱くして8分のノリ(R&B風の軽い揺れ)を出す
      sample :drum_cymbal_closed, amp: (i.even? ? 0.5 : 0.25), finish: 0.3
      # キック: 1拍目と2拍目裏(i==3)でシンコペーション。サビのみ3拍目裏(i==5)を追加して推進力を出す
      sample :drum_bass_hard, amp: 1.0 if [0, 3].include?(i) || (chorus && i == 5)
      if [2, 6].include?(i)
        # スネア: 2・4拍(i==2,6)のバックビート。Aメロは柔らかく、サビは硬いスネアを重ねて厚くする
        sample :drum_snare_soft, amp: 0.8
        sample :drum_snare_hard, amp: 0.5 if chorus
        # Aメロのみスナップ音で隙間を埋め、音数を増やさず変化をつける
        sample :perc_snap, amp: 0.6 if section == :verse
      end
      sleep 0.5
    end
    # サビは4小節ごとにクラッシュで区切りを示す（フレーズの頭が分かり、歌い出しの目印になる）
    sample :drum_cymbal_open, amp: 0.4, finish: 0.4 if chorus && tick % 4 == 0
  end
end

# ---- ベース ----
# 1周 = 1小節(4拍)。各セクションの合計拍数は必ず4にすること（ドラムとずれるため）
live_loop :bass, sync: :drums do
  stop if section == :stop
  use_synth :sine
  bar = tick
  root = bass_note(bar)
  case section
  when :intro
    # イントロはベースを入れず、ドラムだけで始めてAメロでの入りを際立たせる
    sleep 4
  when :verse, :outro
    # ルート中心、控えめ。長く伸ばして歌のスペースを空ける（アウトロも同じで静かに終える）
    # 1拍目ルート(2拍) → 3拍目ルート(1.5拍) → 4拍目裏に5度(0.5拍)で次小節へのつなぎ
    play root, release: 1.2, amp: 1.2
    sleep 2
    play root, release: 0.8, amp: 1.0
    sleep 1.5
    play root + 7, release: 0.4, amp: 0.8
    sleep 0.5
  when :chorus
    # サビ: オクターブ跳躍と5度・4度の動きで躍動感を出す。
    # 音色をサイン波からFMに変えて倍音を足し、小さなスピーカーでも聞こえるようにする
    # 拍の合計: 1+0.5+0.5+1+0.5+0.5 = 4
    use_synth :fm
    [[0, 1], [0, 0.5], [12, 0.5], [0, 1], [7, 0.5], [5, 0.5]].each do |off, dur|
      play root + off, release: dur * 0.9, amp: 0.9, depth: 1
      sleep dur
    end
  end
end
