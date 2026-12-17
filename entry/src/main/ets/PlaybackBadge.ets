import { displaySync, drawing } from '@kit.ArkGraphics2D'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { DrawContext, FrameNode, NodeController, RenderNode, UIContext } from '@kit.ArkUI'
import { Post } from './Feed'
import { TAG } from './Workload'
import { ArkUIViewController, Compose } from '@cpf-kmp-cmp/compose'
import { createWave } from 'libentry.so'

@Component
struct ComposeWave {
  @Require @Prop animated: boolean
  private controller?: ArkUIViewController

  aboutToAppear(): void {
    this.controller = createWave(this.animated)
  }

  build() {
    Stack() {
      Compose({ controller: this.controller, rotationParticipant: false })
    }.width(42).height(20)
  }
}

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

@Component
struct ArkWave {
  @Require @Prop animated: boolean
  private controller: WaveController = new WaveController()
  private sync: displaySync.DisplaySync = displaySync.create()
  private epoch: number = -1

  aboutToAppear(): void {
    if (!this.animated) {
      return
    }
    this.sync.setExpectedFrameRateRange({ min: 60, max: 120, expected: 90 })
    this.sync.on('frame', (info: displaySync.IntervalInfo) => {
      if (this.epoch < 0) {
        this.epoch = info.timestamp
      }
      this.controller.wave.phase = (info.timestamp - this.epoch) * 5e-9
      this.controller.wave.invalidate()
    })
    this.sync.start()
  }

  aboutToDisappear(): void {
    if (this.animated) {
      this.sync.stop()
      this.sync.off('frame')
    }
  }

  build() {
    NodeContainer(this.controller).width(42).height(20)
  }
}

@ComponentV2
export struct PlaybackBadge {
  @Require @Param post: Post
  private compose: boolean = AppStorage.get<Record<string, number>>('options')!.compose !== 0
  private timer: number = -1
  @Local angle: number = 0

  aboutToAppear(): void {
    hilog.info(0, TAG, 'WAVE clip=%{public}d compose=%{public}d animated=%{public}d',
      this.post.id, this.compose ? 1 : 0, this.post.animatedWave ? 1 : 0)
    this.scheduleProgress()
  }

  aboutToDisappear(): void {
    clearTimeout(this.timer)
  }

  // Interpolate the half-second between whole-second player updates.
  @Monitor('post.elapsed')
  scheduleProgress(): void {
    clearTimeout(this.timer)
    const second = this.post.elapsed
    this.timer = setTimeout(() => {
      if (this.post.progress === second && second < this.post.duration) {
        this.post.progress = second + 0.5
      }
    }, 500)
  }

  build() {
    Row({ space: 9 }) {
      if (this.compose) {
        ComposeWave({ animated: this.post.animatedWave })
      } else {
        ArkWave({ animated: this.post.animatedWave })
      }
      Stack() {
        Image(this.post.cover).width(29).height(29).borderRadius(15).objectFit(ImageFit.Cover)
          .rotate({ angle: this.angle })
          .animation({ duration: 10000, curve: Curve.Linear, iterations: -1 })
          .onAppear(() => this.angle = 360)
        Row().width(6).height(6).borderRadius(3).backgroundColor('#101015')
      }
      .width(43).height(43).borderRadius(22)
      .linearGradient({ angle: 35, colors: [['#08080B', 0], ['#53535C', 0.46], ['#101014', 0.75]] })
    }
  }
}
