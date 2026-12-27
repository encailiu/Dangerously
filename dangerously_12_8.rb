# Dangerously 用 伴奏（ドラム＋ベース）12/8拍子版 オリジナル編曲
# 使い方: Sonic Pi で Run すると、`song` の構成どおりに最初から最後まで1回再生して終わります（カウント1小節＋曲61小節、約3分18秒）。
#
# 【song.rb との違い】
# 原曲に合わせ、3連のノリ（6/8・12/8系）、Dマイナー、原曲と同じ長さの構成にした版。
#
# 【設定の根拠】
#  - テンポ: 公開楽譜は「6/8、付点4分=75」。1拍=付点4分なので use_bpm 75
#  - キー・コード: 公開コード譜（Dマイナー）を参考にし、替わる位置は動画の音のベース音程に合わせた
#  - 音が止まる位置: 動画の音量の変化に合わせた（下の `cuts`）
#
# 【編曲の意図】
#  - ボーカルが主役。Aメロは隙間を空け、プリコーラス→サビと段階的に音を足す
#  - 原曲のドラム・ベースのフレーズは写さず、3連バラードの典型的なグルーヴで組む

use_bpm 75          # 1拍 = 付点4分。1小節 = 4拍 = 8分音符12個

key = :D2           # 歌のキーに合わせて変更（例: 半音2つ下げるなら :C2）
step = 1.0 / 3      # 8分音符1個の長さ（拍）
count_in = 1        # 曲の前に入れるカウントの小節数（0 にするとカウントなし）

# ---- コード（keyからの半音オフセット） ----
# ベースなのでルート音だけを持つ。A と Bb は下側に置き、低く落ち着いた動きにする
dm = 0
am = -5
bb = -4
f  = 3
c  = -2
e  = 2             # C/E（Cの和音でベースだけE）用
gm = 5
a7 = -5

# ---- セクションごとのコード進行 ----
# 1行 = 1小節。[ルート, 拍数] を並べ、拍数の合計は必ず4にする
loop_a = [
  [[dm, 2], [am, 2]],
  [[bb, 4]]
]
# サビ前半4小節。「C→Dm→C」は 2拍・1拍・1拍 と細かく動き、A7 は1小節まるごと伸ばす
hook = [
  [[bb, 2], [f, 2]],
  [[c, 2], [dm, 1], [c, 1]],
  [[bb, 2], [f, 2]],
  [[a7, 2], [a7, 2]]
]
chords = {
  intro:  loop_a * 2,
  verse:  loop_a * 2,            # 1番のAメロ（キックとベースなし）
  verse2: loop_a * 2,            # 2番のAメロ（キックとベースあり）
  pre:    loop_a[0, 1] + [[[bb, 4]]] + loop_a[0, 1] + [[[bb, 2], [bb, 2]]],
  pre2:   loop_a[0, 1] + [[[bb, 4]]] + loop_a[0, 1] + [[[bb, 2], [bb, 2]]],
  chorus: hook * 2,
  tag:    loop_a * 2,
  turn:   [[[gm, 4]]],
  # ブリッジ: Dm から始まり、4小節目までは C/E を経由して Gm に着地、最後は A7 でサビへの緊張を作る
  bridge: [
    [[dm, 2], [c, 2]],
    [[gm, 4]],
    [[f, 2], [e, 2]],
    [[gm, 4]],
    [[dm, 2], [c, 2]],
    [[bb, 2], [a7, 2]],
    [[a7, 2], [a7, 2]],
    [[a7, 4]]
  ],
  outro:  loop_a * 2
}

# ---- 音を止める位置 ----
# cuts[セクション][小節番号] = この8分音符（0〜11）以降は、ドラムもベースも完全に休む
# 7 は「3拍目の頭で1発鳴らして止める」、6 は「3拍目に入る前に止める」という意味
# 意図: 原曲と同じ所で伴奏を止め、歌だけを聴かせる
cuts = {
  pre:    { 3 => 6 },            # 1番サビの直前
  pre2:   { 3 => 7 },            # 2番サビの直前
  chorus: { 7 => 7 },            # 毎回のサビの終わり
  bridge: { 6 => 7, 7 => 0 },    # 「gasoline」の歌詞の直後から、ラスサビ直前まで
  outro:  { 3 => 10 }            # 曲の終わり
}

# ---- 曲の構成（時間順）: 合計61小節 ----
song = [
  :intro,                          # 4小節
  :verse, :pre, :chorus, :tag,     # 1番: 4+4+8+4小節
  :verse2, :pre2, :chorus, :turn,  # 2番: 4+4+8+1小節
  :bridge,                         # 8小節
  :chorus, :outro                  # ラスサビ: 8+4小節
]

# ---- ドラム1小節 ----
# section: セクション名 / n: セクション内の小節番号(0始まり) / cut: この8分音符以降は休む（12なら止めない）
# 8分音符12個ぶん = 必ず4拍 sleep する（休む間も sleep は続け、ベースと周期を揃える）
define :drum_bar do |section, n, cut|
  big = (section == :chorus)
  pre = (section == :pre || section == :pre2)

  # キックの位置: イントロと1番のAメロは入れず、2番との差をつける。2番のAメロは1・3拍のみ。
  # プリコーラスとサビは3拍目直前に食い込みを足して前へ進める
  kicks = if section == :intro || section == :verse then []
          elsif pre then [0, 5, 6]
          elsif big then [0, 5, 6, 11]
          elsif section == :bridge then (cut == 7 ? [0, 6] : [0])   # 止める小節は3拍目の1発を鳴らす
          else [0, 6]
          end

  # サビは4小節ごとにシンバルで頭を示す
  sample :drum_cymbal_open, amp: 0.35, finish: 0.5 if big && n % 4 == 0

  12.times do |i|
    if i < cut
      beat_head = (i % 3 == 0)

      # ハイハット: イントロとブリッジは拍頭だけ、Aメロ系は3連の真ん中を抜いて軽く跳ねる。
      # プリコーラスとサビは3連をすべて刻み、流れを密にする
      hat = if section == :intro || section == :bridge then beat_head
            elsif pre || big then true
            else i % 3 != 1
            end
      sample :drum_cymbal_closed, amp: (beat_head ? 0.4 : 0.18), finish: 0.3 if hat

      sample :drum_bass_hard, amp: (big ? 1.0 : 0.8) if kicks.include?(i)

      if section == :bridge
        # ブリッジ: 3拍目だけのスネアでテンポが半分に感じられるようにし、景色を変える。
        # A7 に入ったら（6小節目の3拍目から）連打をだんだん強くし、「gasoline」直後の停止を際立たせる
        pos = (n - 5) * 12 + i - 6
        if pos >= 0
          sample :drum_snare_soft, amp: 0.2 + pos * 0.05
        elsif i == 6
          sample :drum_snare_soft, amp: 0.7
        end
      elsif [3, 9].include?(i) && section != :intro
        # バックビート: Aメロ系はスナップ、プリコーラスで柔らかいスネア、サビで硬いスネアを重ねる
        if big
          sample :drum_snare_soft, amp: 0.8
          sample :drum_snare_hard, amp: 0.5
        elsif pre
          sample :drum_snare_soft, amp: 0.7
        else
          sample :perc_snap, amp: 0.6
        end
      end
    elsif section == :bridge && n == 7 && i >= 9
      # 静寂のあと、4拍目のタムとキックでラスサビへ引き込む（歌い手が入る合図も兼ねる）
      sample :drum_bass_hard, amp: 0.9 if i == 9
      sample [:drum_tom_hi_soft, :drum_tom_mid_soft, :drum_tom_lo_soft][i - 9], amp: 0.8
    end
    sleep step
  end
end

# ---- ベースの1音 ----
# 丸いサイン波を土台に、薄い三角波を1オクターブ上に重ねて小さなスピーカーでも音程が分かるようにする。
# サビは FM 音を足して輪郭を出す
define :bass_note do |note, dur, big|
  opts = { attack: 0.01, sustain: dur * 0.65, release: dur * 0.3 }
  synth :sine, note: note, amp: 1.0, **opts
  synth :tri, note: note + 12, amp: 0.15, **opts
  synth :fm, note: note, amp: 0.4, depth: 1, **opts if big
end

# ---- ベース1小節 ----
# 小節内のコードを順に弾く。音型は [ルートからの半音, 8分音符の個数] で書き、合計はコードの長さに一致させる
# cut 以降の音は鳴らさず、またぐ音は cut で切る。その間も sleep は続けて4拍を守る
define :bass_bar do |section, n, chord_bar, cut|
  if section == :intro || section == :verse
    # イントロと1番のAメロは休み。プリコーラスで初めて低音を入れ、2番のAメロとの差をつける
    sleep 4
  else
    big = (section == :chorus)
    pre = (section == :pre || section == :pre2)
    pos = 0   # 小節内の位置（8分音符）
    chord_bar.each do |off, beats|
      pattern =
        if big && beats == 2
          [[0, 3], [0, 2], [12, 1]]     # サビ: オクターブを3連の裏に置いて弾ませる
        elsif big
          [[0, 2], [0, 1]]              # サビの1拍コード: ルートだけで動きをはっきり聴かせる
        elsif pre && beats == 4
          [[0, 6], [0, 3], [7, 3]]      # プリコーラス: 5度で動きを出し始める
        elsif pre
          [[0, 5], [0, 1]]              # プリコーラス: 次の拍へ向かう短い音を足す
        elsif beats == 4
          [[0, 9], [0, 3]]              # Aメロ・ブリッジなど: 長く伸ばして歌の場所を空ける
        else
          [[0, 6]]
        end
      pattern.each do |interval, count|
        len = [count, cut - pos].min
        bass_note note(key) + off + interval, len * step, big if len > 0
        sleep count * step
        pos += count
      end
    end
  end
end

# ---- 再生 ----
# 1小節ごとに、ベースを別スレッドで同時に開始し、ドラムを現在のスレッドで鳴らす。
# 両方が4拍で終わるため、次の小節の頭が揃い、ずれが蓄積しない。
# カウント: 生演奏のピアノが1小節目の頭を合わせられるよう、1小節（4拍）を木の音で数える。
# 曲中のハイハットと聞き分けられる音色にし、1拍目だけ強くして小節の頭を示す
(count_in * 4).times do |i|
  sample :elec_wood, amp: (i % 4 == 0 ? 1.0 : 0.6)
  sleep 1
end

song.each do |section|
  chords[section].each_with_index do |chord_bar, n|
    cut = (cuts[section] || {})[n] || 12
    in_thread { bass_bar(section, n, chord_bar, cut) }
    drum_bar(section, n, cut)
  end
end
