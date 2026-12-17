import { displaySync, drawing } from '@kit.ArkGraphics2D'
import { DrawContext, FrameNode, NodeController, RenderNode, UIContext } from '@kit.ArkUI'
import { POSTS } from './Feed'

// Only this small canvas records new drawing commands on an animated frame.
class Wave extends RenderNode {
  phase: number = 0
  private pen: drawing.Pen = new drawing.Pen()

  draw(context: DrawContext): void {
    const size = context.sizeInPixel
    const mid = size.height / 2
    const pitch = size.width / 12
    const canvas = context.canvas
    this.pen.setColor(235, 255, 255, 255)
    this.pen.setStrokeWidth(pitch * 0.54)
    this.pen.setCapStyle(drawing.CapStyle.ROUND_CAP)
    canvas.attachPen(this.pen)
    for (let i = 0; i < 12; i++) {
      const half = mid * (0.15 + 0.64 * Math.abs(Math.sin(this.phase + i * 0.69) * Math.cos(i * 1.1 - this.phase * 0.6)))
      const x = (i + 0.5) * pitch
      canvas.drawLine(x, mid - half, x, mid + half)
    }
    canvas.detachPen()
  }
}

class WaveController extends NodeController {
  wave: Wave = new Wave()
  private root?: FrameNode

  makeNode(context: UIContext): FrameNode {
    this.root = new FrameNode(context)
    this.root.commonAttribute.width(42).height(20)
    this.wave.size = { width: 42, height: 20 }
    try {
      this.root.getRenderNode()!.appendChild(this.wave)
    } catch (err) {
      throw new Error('Cannot attach the playback waveform: ' + JSON.stringify(err))
    }
    return this.root
  }
}

// Keep cover rotation on the JSView rerender path seen in the reference trace.
@Component
export struct PlaybackBadge {
  @Require @Prop postId: number
  private sync: displaySync.DisplaySync = displaySync.create()
  private controller: WaveController = new WaveController()
  private epoch: number = -1
  private slot: number = -1
  private lastTime: number = -1
  private anchor: number = 0
  @State angle: number = 0
  @State showWave: boolean = false

  aboutToAppear(): void {
    const start = POSTS[this.postId].waveStart
    this.showWave = start === 0
    const rate = start === undefined ? 30 : 60
    this.sync.setExpectedFrameRateRange({ min: rate, max: rate, expected: rate })
    this.sync.on('frame', (info: displaySync.IntervalInfo) => this.animate(info.timestamp))
    this.sync.start()
  }

  aboutToDisappear(): void {
    this.sync.stop()
    this.sync.off('frame')
  }

  private animate(timestamp: number): void {
    if (this.epoch < 0) {
      this.epoch = timestamp
    }
    const seconds = (timestamp - this.epoch) / 1e9
    const frame = Math.floor(seconds * 30 + 0.04)
    if (frame !== this.slot) {
      this.slot = frame
      this.angle = (frame % 300) * 1.2
    }
    const post = POSTS[this.postId]
    if (this.lastTime !== post.elapsed) {
      this.lastTime = post.elapsed
      this.anchor = seconds
    }
    // The player reports whole seconds. Interpolate just the half-second in between.
    if (seconds - this.anchor >= 0.5 && post.progress === this.lastTime && this.lastTime < post.duration) {
      post.progress = this.lastTime + 0.5
    }
    if (this.showWave) {
      this.controller.wave.phase = seconds * 5
      this.controller.wave.invalidate()
    } else if (post.waveStart !== undefined && post.elapsed >= post.waveStart) {
      this.showWave = true
    }
  }

  build() {
    Row({ space: 9 }) {
      if (this.showWave) {
        NodeContainer(this.controller).width(42).height(20)
      }
      Stack() {
        Image(POSTS[this.postId].cover).width(29).height(29).borderRadius(15).objectFit(ImageFit.Cover)
          .rotate({ angle: this.angle })
        Row().width(6).height(6).borderRadius(3).backgroundColor('#101015')
      }
      .width(43).height(43).borderRadius(22)
      .linearGradient({ angle: 35, colors: [['#08080B', 0], ['#53535C', 0.46], ['#101014', 0.75]] })
    }
  }
}
