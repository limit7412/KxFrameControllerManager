# 設定リファレンス

日本語 | [English](configuration.en.md)

設定ファイルは `$XDG_CONFIG_HOME/KxFrameControllerManager/config.json`（既定は `~/.config/KxFrameControllerManager/config.json`）に置く。
形式は JSON で、書かれていないキーは既定値で埋める。
初回の起動で、全項目を既定値で書き出す。

書き換えたあとは SIGHUP を送ると読み直す。
不正な内容なら直前の設定で動作を続け、何が不正かをログに残す。
起動時に不正だったときは既定値で動き、ファイルは書き戻さない。利用者が直せるよう、そのまま残しておく。

CLI のコマンド（`status`、`disconnect` など）も同じファイルを読む。
CLI は設定ファイルを書き出さず、無いときや不正なときは既定値で動く。

## 全体の構成

```json
{
  "power_off": {
    "enabled": true,
    "target": "pressed",
    "hold_ms": 2000,
    "warn_ms": 1000,
    "cooldown_ms": 3000,
    "confirm_timeout_ms": 3000
  },
  "power_save": {
    "enabled": false,
    "delay_s": 10,
    "brightness": false,
    "brightness_gain": null,
    "performance_profile": true,
    "fade_ms": 2000
  },
  "oyasumivr": {
    "delegate": false
  },
  "input": {
    "priority": "normal",
    "poll_interval_ms": 20,
    "left_button": "view",
    "right_button": "menu"
  },
  "feedback": {
    "haptics": true,
    "amplitude": 0.5
  },
  "steamvr": {
    "openvr_library_path": "",
    "retry_interval_s": 10
  },
  "frame_link": {
    "port": 27062
  },
  "dashboard": {
    "enabled": true
  },
  "update": {
    "check_enabled": true,
    "channel": "stable",
    "auto_update": true,
    "check_interval_h": 6
  },
  "log_level": "info",
  "language": "auto"
}
```

## power_off

長押しで切断する機能の設定（仕様書 3.2 節から 3.4 節）。

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `enabled` | `true` | | 長押しでの切断を使うか |
| `target` | `"pressed"` | `pressed` / `both` | 押した側だけを切るか、左右の両方を切るか |
| `hold_ms` | `2000` | 500 から 10000 | 押し始めてから切断するまでのミリ秒 |
| `warn_ms` | `1000` | 0 以上、`hold_ms` 未満 | 押し始めてから予告の振動を出すまでのミリ秒 |
| `cooldown_ms` | `3000` | 0 から 60000 | 切断の後、次の判定を始めるまでのミリ秒 |
| `confirm_timeout_ms` | `3000` | 100 から 30000 | 切断要求を送ってから、切れたことを確かめるまで待つミリ秒 |

`hold_ms` と `warn_ms` の差は 500 以上にする。
予告の振動を感じてから離すまでの猶予であり、これより短いと中止が間に合わない（仕様書 7.1 節）。

切断の前には、OpenVR のシリアルから先頭の `cv.` を外した値が 27062 の接続中の一覧にあるかを確かめる。
無いとき、または 27062 が報告する左右と食い違うときは切らない。
切れたことは、OpenVR の `VREvent_TrackedDeviceDeactivated` か、27062 の一覧から消えたことで確かめる。
`confirm_timeout_ms` のうちに確かめられなければ 1 回だけ送り直す。

## power_save

両方のコントローラーが切れている間の省電力（仕様書 3.8 節）。
既定では無効にしてある。明るさと画質を変えるため、使う人が有効にする。
有効にしても、明るさを下げる `brightness` は既定で無効であり、別に有効にする。

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `enabled` | `false` | | 省電力を使うか |
| `delay_s` | `10` | 0 から 600 | 両方が切れてから省電力へ入るまでの秒数 |
| `brightness` | `false` | | 明るさ（`steamvr/analogGain`）を下げるか |
| `brightness_gain` | `null` | null か正の数 | 省電力中の明るさ。null なら HMD の最小値を使う。数値は HMD の範囲へ収めて使う |
| `performance_profile` | `true` | | 描画のプロファイル（`steamvr/performanceProfile`）を省電力のものへ切り替えるか |
| `fade_ms` | `2000` | 0 から 10000 | 明るさを下げるのにかけるミリ秒。0 なら 1 回で切り替える |

省電力へ入る条件は、OpenVR で左右のどちらもつながっていない状態が `delay_s` 秒続くことである。
入る直前に 27062 の一覧を取り、接続中のものがあれば入らずに待ち直す。一覧を取れなければ OpenVR の判定だけで入る。

描画のプロファイルは、`steamvr/powersaveSteamOSManagerCustomProfile` に入っている名前へ切り替える。
明るさは、既に省電力の値より暗ければ変えない。

明るさは 1 回で書くと一瞬で変わるため、`fade_ms` をかけて 100 ミリ秒ごとに少しずつ下げる。
戻すときは、`fade_ms` と 500 ミリ秒の小さいほうをかけて上げる。コントローラーをつないだ人を暗い画面の前で待たせないためである。
元の明るさが未設定で読めないときは、今の明るさが分からないので 1 回で切り替える。

描画のプロファイルは、切り替えた直後に 0.5 秒ほど画面が暗転する。
明るさも下げる設定なら、入るときは明るさを下げきってから切り替え、戻るときは先に切り替えて 0.5 秒待ってから明るさを上げる。
暗転は無くならないが、暗い画面の上で起きるので目立たない。
明るさを下げない設定では、描画のプロファイルを 1 回で切り替えるので、暗転がそのまま見える。

変える前の値は `~/.local/state/KxFrameControllerManager/power_save.json` に書いてから変える。
どちらかのコントローラーがつながったとき、省電力を無効にしたとき、常駐を止めたとき、SteamVR が終了するときに、このファイルの値へ戻して消す。

つながったことは、OpenVR と 27062 の両方で見る。
コントローラーの電源を入れてから OpenVR がつながったと報告するまでに、分単位で遅れた例がある（2026-11-17）。
無線の接続は 27062 の一覧に先に現れるため、省電力中は一覧を約 2 秒ごとに取り、接続中のものがあれば OpenVR の報告を待たずに戻す。
一覧を取れない間は、OpenVR の報告だけで戻る。

戻せずに終わったときはファイルが残り、次に常駐が SteamVR へつながったときに戻す。
元が未設定だったキーは、値を書き戻さずにキーを消す。

明るさは、書く前に今の値を読む。
本ツールが最後に書いた値と違っていれば、ほかのツールか使う人が変えたとみなし、それ以上は書かない。元の値へも戻さず、ファイルからも外す。
下げている途中で変えられたとき、下げ終えた後で変えられたとき、戻している途中で変えられたときのどれも同じである。
描画のプロファイルは、明るさを変えられていても切り替えて戻す。

この判定には、当てはまらない場合が 2 つある。

- `fade_ms` が 0 のときは、入るときに読んだ直後に書く。ほかのツールが下げている途中の値を元の値として残しても、それに気付けない。戻るときに今の値と書いた値を比べる判定は働く
- 最後に書いた値は、常駐が動いている間しか覚えていない。戻せずに終わって次の起動で戻すときは、比べずにファイルの値を書く

## oyasumivr

[OyasumiVR](https://github.com/Raphiiko/OyasumiVR) と併用するときの設定。

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `delegate` | `false` | | OyasumiVR の helper が動いていて、Steam Link で PC につないでいる間、画面の明るさを OyasumiVR に任せるか |

OyasumiVR は PC で動き、ヘッドセットへ入れた helper（`oyasumivr-frame-helper`）を通して画面の明るさ（`steamvr/analogGain`）を変える。
本ツールの省電力も同じキーを書き換えるため、`power_save.brightness` を有効にして併用すると、片方が下げている途中の値をもう片方が「元の明るさ」として覚え、後で書き戻すことがある。

`delegate` を `true` にすると、helper が動いていて、ヘッドセットが Steam Link で PC につないでいる間は、省電力へ入っても明るさを変えない。
このとき `power_save.brightness`、`brightness_gain`、`fade_ms` は使われず、明るさは OyasumiVR の設定に従う。
描画のプロファイルの切り替え（`power_save.performance_profile`）と、コントローラーの切断は変わらない。

任せるかを見るのは、省電力へ入るときである。
本ツールが明るさを下げた後で任せることになった場合、下げた明るさは本ツールが元へ戻す。

helper が動いていることだけを条件にしないのは、helper が PC とつながっていなくても動き続けるためである。
PC で OyasumiVR が起動していれば、Steam Link でつないでいなくても helper との接続（38440）は張られる。
しかし OyasumiVR が明るさを変えるのは、PC の SteamVR をヘッドセットで見ている間である。
helper だけを見て任せると、ヘッドセットだけで使う間は、誰も明るさを下げなくなる。

helper と Steam Link の状態は次のように調べる。helper の通信の口（38440）には尋ねない。

- helper が入っているか: `~/.local/share/oyasumivr_helper/current/oyasumivr-frame-helper` があるか
- helper の版: `current` のリンク先（`releases/<版>`）の名前
- helper が動いているか: 実行ファイルの名前が `oyasumivr-frame-helper` のプロセスがあるか
- Steam Link で PC につないでいるか: 実行ファイルの名前が `vrlink` のプロセスがあるか

`vrlink` は Steam Link の受け手で、ヘッドセットが PC へつなぐと SteamVR が起動し、切ると終える。
PC の Steam との接続（27036）は、つないでいない間も張られたままなので、判定に使えない。

調べた結果は 5 秒のあいだ使い回す。
Steam Link を切ってから 5 秒以内に省電力へ入ると、その 1 回は任せたままになることがある。
状態と版、Steam Link でつないでいるかは、設定画面の「連携」のタブと `status` コマンドで見られる。

## input

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `priority` | `"normal"` | `normal` / `overlay_global` | SteamVR Input のアクションセットの優先度（仕様書 3.1 節） |
| `poll_interval_ms` | `20` | 1 から 100 | 主ループの周期。入力の状態を読む間隔でもある |
| `left_button` | `"view"` | `view` / `dpad_up` / `dpad_down` / `dpad_left` / `dpad_right` / `bumper` / `thumbstick` | 既定バインドで左手の長押しに使うボタン |
| `right_button` | `"menu"` | `menu` / `a` / `b` / `x` / `y` / `bumper` / `thumbstick` | 既定バインドで右手の長押しに使うボタン |

`overlay_global` は他のアプリがフォーカス中でも読めるが、SteamVR の「Experimental overlay input overrides」が要り、割り当てたボタンはゲーム側で効かなくなる。

ボタンの割り当ては 2 通りある。

- `left_button` と `right_button`（設定画面からも変えられる）：本ツールが書き出す既定バインドを書き換える。変えると、本ツールは SteamVR への接続を 1 回張り直して読ませる
- SteamVR のコントローラーバインド画面：KxFrameControllerManager を選び、「このコントローラーを切断（長押し）」を好きなボタンへ割り当てる。ここで選んだバインドがあれば、SteamVR はそちらを使い、`left_button` と `right_button` は効かない

選べるボタンは、その手にあって押し込みを持つものに限る。
Steam ボタンはアプリから読めない見込みのため、トリガーとグリップはゲームで常に使うため外してある。

## feedback

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `haptics` | `true` | | 予告と切断の直前に振動させるか |
| `amplitude` | `0.5` | 0.0 から 1.0 | 振動の強さ |

## steamvr

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `openvr_library_path` | `""` | | `libopenvr_api.so` の場所。空なら既定の場所を探す |
| `retry_interval_s` | `10` | 1 から 600 | SteamVR が動いていない間に、つなぎ直す間隔。つながった後に SteamVR Input のアクションを読ませられなかったときも、この間隔でやり直す |

`openvr_library_path` が空のときは、次の順に探す。

1. `/opt/steamvr/bin/linuxarm64/libopenvr_api.so`（Steam Frame の SteamOS の場所）
2. `~/.config/openvr/openvrpaths.vrpath` の `runtime` に書かれた各ディレクトリの `bin/linuxarm64/libopenvr_api.so`

場所を指定したときは、そこだけを見る。
指定した場所に無いときに別の場所のものを黙って使うと、どれを読んだのかが分からなくなるためである。

## frame_link

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `port` | `27062` | 1 から 65535 | ヘッドセット内の SteamVR ウェブサーバーのポート |

## dashboard

SteamVR のダッシュボードに出す設定画面のタブ。

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `enabled` | `true` | | タブを出すか |

これは設定画面からは変えられない。画面から切ると、画面へ戻る道が無くなるためである。
タブを作れなかったとき（libcairo が無い、SteamVR が断ったなど）はログに残し、次に SteamVR へつながるまでタブなしで常駐を続ける。

## update

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `check_enabled` | `true` | | 新しい版を探すか。偽なら自動更新も止まる |
| `channel` | `"stable"` | `stable` / `test` | `stable` は正式リリースだけを、`test` はプレリリース（`X.Y.Z-testN`）も見る。自動更新と `update` コマンドと設定画面の「更新を確認」に効く。`test` は開発者向けである（[リリースチャンネル](#リリースチャンネル)） |
| `auto_update` | `true` | | 新しい版を見つけたら、自動で置き換えて常駐を起動し直すか。偽なら、常駐の起動時に見つけた版をログに残すだけにする。自動更新のタイマーが無い環境（自動更新より前の版から `update` で上げた場合）でも同じくログに残し、`install` のやり直しを促す |
| `check_interval_h` | `6` | 1 から 168 | 自動更新が新しい版を探す間隔（時間） |

### 自動更新の流れ

自動更新は、`install` が書き出す systemd のタイマー（`kx-frame-controller-manager-update.timer`）が受け持つ。
タイマーは 30 分ごとに `update --auto` を起こし、前回の確認から `check_interval_h` が経っていれば次のとおり進める。

1. GitHub Releases から `channel` に合う最新の版を探す
2. 新しければ実行ファイルを `~/.local/bin/kx-frame-controller-manager.new` へ取り、digest と照合する
3. 取ったものを `version` で試しに起動し、その版を名乗ることを確かめる。ヘッドセットで起動できない添付（glibc の版やアーキテクチャの誤り）はここで落ちる
4. 今の実行ファイルを `kx-frame-controller-manager.old` へ残してから置き換える
5. 常駐が動いていれば再起動し、新しい版が 60 秒以内に起動の印（`~/.local/state/KxFrameControllerManager/running.json`）を残すこと、その後 20 秒落ちずに動き続けることを確かめる
6. 確かめられなければ `.old` へ戻して再起動し、その版を `~/.local/state/KxFrameControllerManager/update.json` に覚える。覚えた版は自動では二度と入れない

手で `update` を実行したときも同じ流れで置き換え、起動を確かめ、起動しなければ戻す。
手で実行したときは `auto_update` と `check_interval_h` を見ず、自動更新が覚えた版も入れる。
利用者が明示的に入れようとしているためである。

### リリースチャンネル

`channel` は更新で取るリリースの範囲を決める。

| 値 | 取るリリース |
| --- | --- |
| `stable` | 正式リリース（タグ `X.Y.Z`）だけ |
| `test` | 正式リリースに加えて、プレリリース（タグ `X.Y.Z-testN`）も |

プレリリースは master へ取り込むたびに自動で作られ、実機で試していない変更を含む。
そのため `test` は開発者が試すためのチャンネルとし、既定は `stable` とする。

切り替えは `channel` コマンドで行う。

```sh
~/.local/bin/kx-frame-controller-manager channel        # 今のチャンネルを表示する
~/.local/bin/kx-frame-controller-manager channel test   # test へ切り替える
~/.local/bin/kx-frame-controller-manager channel stable # stable へ戻す
```

`channel` は設定ファイルの `update.channel` を書き換え、常駐が動いていれば設定を読み直させる。
あわせて自動更新の前回の確認時刻を消すため、自動更新が有効なら次のタイマー（30 分以内）で新しいチャンネルの版を確かめる。
すぐに入れたいときは続けて `update` を実行する。
設定ファイルを手で書き換えて `systemctl --user reload kx-frame-controller-manager` を実行しても同じ設定になるが、確認時刻は消えないため、次の確認は `check_interval_h` が経ってからになる。

`test` から `stable` へ戻しても、入っているプレリリースを古い正式リリースへ戻すことはしない。
版の順序では `X.Y.Z-testN` は `X.Y.Z` より古く、`X.Y.(Z-1)` より新しい。
そのため、同じ `X.Y.Z` かそれより新しい正式リリースが出た時点で置き換わる。
すぐに正式リリースへ戻したいときは、導入の 1 行を `--version` 付きで実行する（[セットアップガイド](setup.md)）。

設定画面にはチャンネルの切り替えを置いていない。
画面は一般の利用者も触るため、押し間違えで実機未確認のプレリリースが入る経路を作らないためである。
`test` のときだけ、「更新」のタブの「今の版」に `（test チャンネル）` を添えて、プレリリースが入りうる状態だと分かるようにする。

### 設定画面

設定画面の「更新」のタブからは `auto_update` と `check_interval_h` を変えられる。
間隔は 1、2、3、6、12、24、48、72、168 時間の段を順に動く。
同じタブの「今すぐ更新」は、手で `update` を実行したときと同じ扱いになる。

間隔の判定を実行ファイルの側に置いたのは、`check_interval_h` を変えるたびにタイマーを書き換えずに済むようにするためである。
設定を変えた後は、`systemctl --user reload` も `install` のやり直しも要らない。次にタイマーが起きたときに読まれる。

自動更新の記録は次で読める。

```sh
systemctl --user list-timers kx-frame-controller-manager-update.timer
journalctl --user -u kx-frame-controller-manager-update
```

## 全般

| キー | 既定 | 範囲 | 意味 |
| --- | --- | --- | --- |
| `log_level` | `"info"` | `trace` / `debug` / `info` / `notice` / `warn` / `error` / `fatal` / `none` | ログの水準 |
| `language` | `"auto"` | `auto` / `ja` / `en` / `zh-Hans` / `zh-Hant` / `ko` / `de` / `fr` / `es` / `ru` | 設定画面、CLI、SteamVR のバインド画面に出る名前の表示言語。設定画面の「全般」タブでも切り替えられる |

`auto` は次の順に見て、最初に決まった言語を使う。

1. Steam の表示言語（`~/.steam/registry.vdf` の `language`）。SteamVR とダッシュボードもこれに従う
2. 環境変数 `LC_ALL`、`LC_MESSAGES`、`LANG` のうち最初に値のあるもの
3. どちらも扱えない言語なら `en`

Steam の表示言語は、常駐が SteamVR へつながるたびに読み直す。Steam で言語を変えると SteamVR ごと起動し直すため、次につながった時点で切り替わる。

`ja` と `en` 以外は機械翻訳である。設定画面の「全般」タブにもそう出る。

ログそのものは `language` に依らず日本語で書く。開発者が読み比べるためである。
