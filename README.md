<img src="docs/images/logo.svg" alt="KxFrameControllerManager のロゴ" width="96" height="96">

# KxFrameControllerManager

日本語 | [English](README.en.md)

KxFrameControllerManager は、Steam Frame のコントローラーをボタンの長押しで切断（電源 OFF 相当）にするツールである。
ヘッドセットの上で常駐し、VR の中から操作できる。
両方のコントローラーが切れている間は、画面の明るさと描画の質を下げて電池と発熱を抑えることもできる（既定では無効）。

## できること

- 左コントローラーの View ボタン、または右コントローラーの Menu ボタンを 2 秒押し続けると、そのコントローラーが切れる
- 切れたコントローラーは、ボタンを押せば再びつながる
- SteamVR のダッシュボードに出る「KxFCM」のタブで、状態の確認、今すぐの切断、ボタンと時間と省電力の設定、更新、表示言語の切り替えができる
- 新しい版を自動で確かめて入れ替える。入れ替えた版が起動しなければ元の版へ戻す

## 動作要件

- Steam Frame（SteamOS）。ヘッドセットの端末でコマンドを打てること
- SteamVR

SteamVR が動いていない間、本ツールは何もせずに待つ。

## 導入

ヘッドセットの端末で次の 1 行を実行する。
端末は、デスクトップモードの Konsole か、Developer Mode を有効にしたうえで PC からの ssh で開ける。

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash
```

最新の正式リリースを入れて、ログイン中は常に動くように登録し、起動する。
sudo は要らず、ホームの外には何も書かない。

入れ終わったら、SteamVR を動かして左右のコントローラーをつなぎ、次のコマンドで確かめる。

```sh
~/.local/bin/kx-frame-controller-manager status
```

`SteamVR: つながりました`、`27062: 届きました`、左右それぞれの `シリアルが一致しました` が出れば使える。
版を指定して入れる方法や、tar.gz を手で入れる方法は[セットアップガイド](docs/setup.md)にある。

## 使い方

### コントローラーを切る

切りたいコントローラーのボタンを押し続ける。
既定では、左は View ボタン、右は Menu ボタンである。

1. 1 秒で短く 1 回振動する。これは予告であり、ここで離せば切らない
2. 2 秒で短く 2 回振動し、押した側のコントローラーが切れる

切れたコントローラーは、どれかのボタンを押すと再びつながる。

### 設定画面

本ツールが動いていて SteamVR へつながっている間は、SteamVR のダッシュボードの下の並びに「KxFCM」のタブが出る。
タブを開き、コントローラーのポインタで操作する。
変えた設定はその場で保存され、すぐに反映される。

状態の見方、各タブで変えられること、省電力と OyasumiVR との併用は[使い方ガイド](docs/usage.md)にある。
更新、終了と自動起動、アンインストール、困ったときの対処も同じガイドにまとめた。

## ドキュメント

- [使い方ガイド](docs/usage.md)：設定画面、省電力、OyasumiVR との併用、更新、終了と自動起動、アンインストール、困ったとき
- [セットアップガイド](docs/setup.md)：導入の詳細、ファイルの置き場所、常駐の管理
- [設定リファレンス](docs/configuration.md)：設定ファイルの全項目
- [開発状況](docs/status.md)：実装済みの機能と、実機で確かめたこと・まだ確かめていないこと
- [設計](docs/architecture.md)
- [開発ガイド](docs/development.md)
- [27062 のメッセージ](docs/protocol-27062.md)

## ライセンス

MIT License。依存するソフトウェアの表記は [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) にある。
