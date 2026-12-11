require "ovr_overlaykit_cr"

# 描く先は、共通のライブラリ ovr_overlaykit_cr が持つ。
#
# Canvas と、libcairo で描く実装がそれにあたる。
# もとはこのディレクトリにあり、KxNotifyUtils と同じ内容を別々に持っていた（KxNotifyUtils の issue #131）。
#
# ここでは、ライブラリの型へ Dashboard の中の名前を付ける。
# 画面（View）と進め方（Usecase）は、これまでと同じ名前で描く先を呼べる。
#
# SteamVR へタブを出す手段と、タブの寿命の管理も、ライブラリのものを使う。
# OpenVR の接続そのものは、ボタン入力と共有するので、このアプリの SteamVR::Repository が持つ。
# ライブラリには、その接続を借りる SharedOpenVROverlay で渡す。
module Dashboard
  alias Color = OvrOverlaykit::Color
  alias Align = OvrOverlaykit::Align
  alias Canvas = OvrOverlaykit::Canvas
  alias CairoCanvas = OvrOverlaykit::CairoCanvas
  alias OverlayRepository = OvrOverlaykit::OverlayRepository
  alias SharedOpenVROverlay = OvrOverlaykit::SharedOpenVROverlay
end
