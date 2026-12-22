# セットアップガイド

日本語 | [English](setup.en.md)

ヘッドセット（Steam Frame）へ入れて、長押しでコントローラーを切断できるようにするまでの手順である。
sudo は使わず、ホームの外へは何も書かない。

## 動作要件

- Steam Frame（SteamOS、aarch64）。Developer Mode を有効にし、ssh で入れること。デスクトップモードの Konsole でもよい
- SteamVR（動いていない間は何もせずに待つ）

## 1. ヘッドセットの端末を開く

以降のコマンドは、どれもヘッドセットの上で実行する。
端末は次のどちらかで開ける。

- ヘッドセットでデスクトップモードへ切り替え、Konsole を起動する
- Steam Frame の設定で Developer Mode を有効にし、PC から ssh で入る

[sdev](https://github.com/neguse/sdev) の `sdev shell <IP> '<コマンド>'` でも同じコマンドを流せる。
ただし、この経路で `systemctl --user` が使えるかはまだ確かめていない。
導入の最後で systemd への登録が失敗したときは、上のどちらかで入り直して実行する。

## 2. 入れる

次の 1 行で入れる。

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash
```

このスクリプト（`packaging/get.sh`）は、次の順に進む。

1. この端末が aarch64 の Linux で、root でないことを確かめる
2. [Releases](https://github.com/limit7412/KxFrameControllerManager/releases) から最新の正式リリースを選び、`KxFrameControllerManager-<版>-linux-aarch64.tar.gz` を `~/.cache/KxFrameControllerManager/` の下へ取ってくる
3. 展開して中の `install.sh` を実行し、終わったら作業用のディレクトリを消す

`install.sh` は実行ファイルを `~/.local/bin/kx-frame-controller-manager` へ置き、`kx-frame-controller-manager install` を呼ぶ。
`install` は systemd のユーザーユニットと自動更新のタイマーを `~/.config/systemd/user/` へ書き出し、有効にして起動する。
ログインしている間は常駐し、SteamVR が動いていなければ何もせずに待つ。

最新の正式リリースが選ばれるのは、GitHub の `/releases/latest` が正式リリースだけを指すためである。
プレリリースを入れるときと、版を指定するときは、オプションを `bash -s --` の後ろに書く。

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --prerelease
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --version 0.1.0
```

`--prerelease` が選ぶのは今回入れる版だけであり、以後の自動更新と `update` は設定の `update.channel` に従う。
既定の `stable` のままなら、入れたプレリリースは次の正式リリースで置き換わる。

開発者として以後もプレリリースを追うときは、`--channel test` を付ける。
プレリリースを含めて最も新しい版を入れたうえで、`update.channel` を `test` に切り替える。
`--channel stable` を付ければ `stable` へ戻せる。
何も付けなければ、チャンネルは今の設定のまま変えない。

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --channel test
```

入れた後に切り替えるときは `kx-frame-controller-manager channel test` を使う（[設定リファレンス](configuration.md#リリースチャンネル)）。

### tar.gz を手で入れる

スクリプトを流したくないときは、tar.gz を Releases から取り、ヘッドセットへ送って展開する。

```sh
tar -xzf KxFrameControllerManager-<版>-linux-aarch64.tar.gz
cd KxFrameControllerManager
./install.sh
```

## 3. 疎通を確かめる

SteamVR を動かし、左右のコントローラーをつないだ状態で `status` を実行する。

```sh
~/.local/bin/kx-frame-controller-manager status
```

`SteamVR: つながりました`、`27062: 届きました`、左右それぞれの `シリアルが一致しました`、`長押しの検出: できます` が出れば、長押しで切断できる。
一致しない手は、安全のため長押ししても切らない。

`長押しの検出` の行だけは、`status` が自分で調べた結果ではなく、常駐が残した記録である。
`status` は常駐とは別に SteamVR へつなぐため、常駐がボタンの入力を読める状態かどうかは、常駐に書かせないと分からない。
`できません` と出たときの見方は[うまく動かないとき](#うまく動かないとき)にある。

長押しを経ずに切断して確かめることもできる。

```sh
~/.local/bin/kx-frame-controller-manager disconnect left
```

切れたコントローラーは、ボタンを押すと再びつながる。

## 4. 使う

左コントローラーの View ボタン、または右コントローラーの Menu ボタンを押し続ける。

1. 1 秒で短く 1 回振動する（予告）。ここで離せば中止できる
2. 2 秒で短く 2 回振動し、押した側のコントローラーが切れる

時間と切る範囲は設定（[設定リファレンス](configuration.md)の `power_off`）で変えられる。
割り当てるボタンは、設定画面で変えるか、SteamVR のコントローラーバインド画面で KxFrameControllerManager を選んで変える。

## 設定画面

常駐が SteamVR へつながっている間は、SteamVR のダッシュボードの下の並びに「KxFCM」のタブが出る。
タブを開くと設定画面が出て、コントローラーのポインタで操作する。

画面では次のことができる。

- 常駐の状態を見る（SteamVR、左右のコントローラー、切断機能、省電力）
- 左右のコントローラーを今すぐ切断する。誤って触れないよう、ボタンは 2 回押しで動く。1 回目から 4 秒たつと取り消される
- 長押しに使うボタン、時間、切る範囲、振動、省電力を、左右の矢印か − と ＋ で 1 段ずつ変える
- 「連携」のタブで、OyasumiVR の helper の状態と版を見て、明るさを OyasumiVR に任せるかを切り替える
- 「更新」のタブで、自動更新の有無と確認の間隔を変え、今の版、最後に確認した時刻、更新の進み具合と最後の結末（元の版へ戻したことを含む）を見る
- 「更新を確認」で新しい版があるかだけを見る。「今すぐ更新」（2 回押し）で、間隔を待たずに更新する
- 「全般」のタブで、表示言語と自動起動を切り替え、「KxFCM を終了」（2 回押し）で常駐を終える

状態の「切断機能」は、ヘッドセット内の SteamVR ウェブサーバー（`127.0.0.1:27062`）へ届くかを表す。
本ツールはこのサーバーへ切断要求を送ってコントローラーを切るため、届かない間は長押しでも画面のボタンでも切断できない。
確かめるのは SteamVR へつながるたびに 1 回で、表示はそのときの結果である。「使えません」と出ていても、切断の直前にはもう一度試す。まだ確かめていなければ「未確認」と出る。
CLI の `status` では、同じ結果が `27062: 届きました` または `27062: 届きません` と出る。

「今すぐ更新」は、手で `update` を打ったときと同じ流れで置き換え、起動を確かめ、起動しなければ戻す。
新しい版を入れると常駐が再起動するため、タブは一度消えて、新しい版で出直す。
常駐を `install` で systemd のユニットとして入れていなければ、このボタンは押せない。

変えるたびに設定ファイルへ書き、すぐに反映する。
誤りがあれば保存せず、何が誤りかを画面に出す。

長押しのボタンを変えたときは、ダッシュボードを閉じた後で本ツールが SteamVR への接続を張り直し、新しい割り当てを読ませる。
SteamVR そのものは再起動しない。

画面は libcairo で描く。SteamOS には入っているが、見つからなければタブを出さずに常駐を続ける。
タブが要らなければ設定 `dashboard.enabled` を `false` にする。

## 置き場所

どれもホームの下に置き、`~` の外には書かない。

| ファイル | 場所 |
| --- | --- |
| 実行ファイル | `~/.local/bin/kx-frame-controller-manager` |
| 設定 | `~/.config/KxFrameControllerManager/config.json` |
| vrmanifest とアクションマニフェスト | `~/.local/share/KxFrameControllerManager/` |
| ログ | `~/.local/state/KxFrameControllerManager/logs/` |
| 省電力で変える前の値 | `~/.local/state/KxFrameControllerManager/power_save.json` |
| 長押しを検出できる状態かの記録 | `~/.local/state/KxFrameControllerManager/detection.json` |
| アイコンの「閉じる」で休んでいる間の記録 | `~/.local/state/KxFrameControllerManager/standby.json` |
| systemd のユニット | `~/.config/systemd/user/kx-frame-controller-manager.service` |
| 「プログラムを起動」の項目 | `~/.local/share/applications/kx-frame-controller-manager.desktop` |

## 常駐の管理

```sh
systemctl --user status kx-frame-controller-manager   # 状態
systemctl --user reload kx-frame-controller-manager   # 設定を読み直す（SIGHUP）
systemctl --user restart kx-frame-controller-manager  # 起動し直す
journalctl --user -u kx-frame-controller-manager      # ログ
```

ログは `~/.local/state/KxFrameControllerManager/logs/` にも日ごとに残る。

### 終了と自動起動

設定画面の「KxFCM を終了」は、常駐を終了コード 0 で終える。
ユニットは `Restart=on-failure` なので、systemd は起動し直さない。
`systemctl --user stop` と同じく、ユニットは止まった状態になる。
更新が走っている間はこのボタンを押せない。置き換えた版の起動を確かめている最中に止めると、起動しなかったものと取り違えて元の版へ戻すためである。

ダッシュボードのアイコンに出る「閉じる」は、常駐を終えない。タブを消して SteamVR から手を引き、次に SteamVR が起動するまで休む。
休んでいる常駐は、`start` コマンドか VR のメニューの「プログラムを起動」ですぐに戻せる。

自動起動は、ユニットの `enable` と `disable` そのものである。設定ファイルには持たない。
ユニットは `default.target` に掛けてあり、systemd のユーザーセッションが始まるとき（Frame の起動後にログインしたとき）に起動する。
設定画面の切り替えと次のコマンドは、どれも今の常駐を起動も停止もしない。

```sh
~/.local/bin/kx-frame-controller-manager start           # 常駐を起動する（systemctl --user start と同じ）
~/.local/bin/kx-frame-controller-manager stop            # 常駐を止める（自動起動は変えない。走っている更新があれば終わるのを待つ）
~/.local/bin/kx-frame-controller-manager autostart       # 自動起動の状態を表示する
~/.local/bin/kx-frame-controller-manager autostart off   # 自動起動を無効にする（on で有効）
```

自動更新のタイマーは、自動起動を無効にしても止めない。
タイマーから起きた更新は、常駐が止まっていれば実行ファイルを置き換えるだけで、常駐を起動しない。
終了した常駐や、自動起動を無効にした常駐を、更新が勝手に起こすことはない。

### VR のメニューからの起動

VR のメニューの「プログラムを起動」には「KxFrameControllerManager」が出る。
選ぶと `start` を実行する。常駐が既に動いていれば何も起きない。

この一覧は Steam が作る。
Steam は `~/.local/share/applications/` などにある `.desktop` ファイルを集めて並べ、選ばれたらその `Exec` の行を実行する。
vrmanifest の登録はこの一覧に関わらない。
本ツールは `install` のときと、常駐が起動するたびに `kx-frame-controller-manager.desktop` を書き出す。
常駐の起動のたびに書くのは、自動更新が `install` を通らずに版を上げるためである。
この項目が無い版から自動更新で上げた環境にも、新しい版が起動した時点で入る。
`uninstall` はこのファイルも消す。
Steam のファイル（`shortcuts.vdf` など）は書き換えない。

書き出した直後は一覧に出ないことがある。
Steam が一覧を作り直すまでの間である。一覧を一度開き直すか、Frame を再起動すると出る。

`install` をやり直すと（導入の 1 行の再実行を含む）、自動起動は有効に戻る。
`install` は導入の手順そのものであり、利用者が明示して実行するためである。

## 更新と削除

新しい版は、既定では 6 時間ごとに自動で確かめて置き換える。
置き換えた版が起動しなければ、元の版へ戻す。
間隔の変え方と止め方は[設定リファレンス](configuration.md)の `update` にある。

```sh
~/.local/bin/kx-frame-controller-manager update     # 待たずに確かめ、新しい版があれば置き換えて起動し直す
~/.local/bin/kx-frame-controller-manager uninstall  # ユニットとタイマーを止めて消し、「プログラムを起動」の項目も消す
```

導入の 1 行をもう一度実行しても、最新の版へ置き換えて起動し直す。

`uninstall` は実行ファイルと設定を消さない。
すべて消すときは、続けて次を消す。

```sh
rm -f ~/.local/bin/kx-frame-controller-manager ~/.local/bin/kx-frame-controller-manager.old
rm -rf ~/.config/KxFrameControllerManager ~/.local/share/KxFrameControllerManager ~/.local/state/KxFrameControllerManager
```

省電力を使っていた場合は、`~/.local/state/KxFrameControllerManager/power_save.json` が残っていないことを先に確かめる。
残っていれば、省電力で変えた明るさと描画のプロファイルがまだ戻っていない。
SteamVR を動かした状態で常駐を一度起動すると戻る。

## うまく動かないとき

`status` で `SteamVR: つながりません` と出るときは、SteamVR が動いていないか、SteamVR のライブラリが既定の場所（`/opt/steamvr/bin/linuxarm64/libopenvr_api.so`）に無い。
後者なら設定の `steamvr.openvr_library_path` に実際の場所を書く。

`27062: 届きません` と出るときは、SteamVR のウェブサーバーが応えていない。
SteamVR の更新でプロトコルが変わった可能性もある。`log_level` を `debug` にすると、送受信したバイト列がログに出る。

```json
{ "log_level": "debug" }
```

`長押しの検出: できません` と出るときは、括弧の中の理由で分かれる。

- **常駐が動いていません**：`start` で起動する。常駐が落ちたときもこの表示になる
- **常駐が SteamVR へつながっていません**：SteamVR が動いていれば、常駐は `steamvr.retry_interval_s`（既定 10 秒）ごとに接続をやり直す。少し待ってからもう一度 `status` を見る
- **SteamVR Input のアクションを読ませられずにやり直しています**：SteamVR の起動直後は応答が遅く、読ませるのに失敗することがある。常駐は同じ間隔でやり直すので、多くは待てば `できます` に変わる。表示された時刻から長く続いているなら、ログで `SetActionManifestPath` の失敗を確かめる
- **この SteamVR では SteamVR Input を使えません**：SteamVR の版が、本ツールの使うインターフェースに合っていない。待っても直らない

読ませられない場合と使えない場合は、`status` の終了コードが 1 になる。
常駐を止めてある場合や、設定で長押しを無効にしてある場合は、利用者が選んだ状態なので 1 にしない。

ゲーム中に長押しが効かないときは、ゲームが入力を取っている可能性がある。
設定の `input.priority` を `overlay_global` にし、SteamVR の「Experimental overlay input overrides」を有効にする。
この場合、割り当てたボタンはゲーム側で効かなくなる。
