import { displaySync } from '@kit.ArkGraphics2D'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Options, TAG, Workload } from '../Workload'
import { Reactions } from '../Reactions'
import { LoadPanel } from '../LoadPanel'

const TITLES: string[] = ['海平线上的第一束光', '云层之上的日出', '城市醒着的夜晚']
const PLACES: string[] = ['海岸线', '雪山之巅', '城市夜航']
const POSTERS: Resource[] = [$r('app.media.coast'), $r('app.media.summit'), $r('app.media.city')]
const CLIPS: Resource[] = [$rawfile('coast.mp4'), $rawfile('summit.mp4'), $rawfile('city.mp4')]

@Entry
@ComponentV2
struct Index {
  private opt: Options = new Options()
  private sync: displaySync.DisplaySync = displaySync.create()
  private player: VideoController = new VideoController()
  private playing: boolean = false
  private epoch: number = -1
  private lastSlot: number = -1
  private report: number = 0
  @Local work?: Workload
  @Local settings: boolean = false
  @Local paused: boolean = false
  @Local scene: number = 0
  @Local videoError: boolean = false

  aboutToAppear(): void {
    if (!this.opt.valid()) {
      hilog.error(0, TAG, 'INVALID %{public}s', this.opt.describe())
      return
    }
    this.work = new Workload(this.opt)
    this.sync.on('frame', (info: displaySync.IntervalInfo) => this.frame(info.timestamp))
  }

  onPageShow(): void {
    if (this.work && !this.settings && !this.paused) {
      this.run()
    }
  }

  onPageHide(): void {
    this.sync.stop()
    hilog.info(0, TAG, 'HIDDEN')
  }

  aboutToDisappear(): void {
    this.sync.off('frame')
  }

  private run(): void {
    this.epoch = -1
    this.lastSlot = -1
    this.report = 0
    this.sync.start()
  }

  private frame(ns: number): void {
    // Let the video start before saturating the UI thread with large batches.
    if (this.opt.video && !this.playing) {
      return
    }
    if (this.epoch < 0) {
      this.epoch = ns
    }
    const ms = (ns - this.epoch) / 1e6
    // Skip missed slots. Never issue a burst of catch-up writes after a slow frame.
    const slot = Math.floor((ms + 1) * this.opt.hz / 1000)
    if (slot > this.lastSlot) {
      this.work!.advance()
      this.lastSlot = slot
    }
    if (ms >= this.report + 1000) {
      this.report = ms
      hilog.info(0, TAG, 'TICK ms=%{public}d ticks=%{public}d', Math.round(ms), this.work!.ticks)
    }
  }

  private pause(): void {
    this.paused = !this.paused
    hilog.info(0, TAG, this.paused ? 'PAUSE' : 'RESUME')
    if (this.paused) {
      this.sync.stop()
      if (this.opt.video) {
        this.player.pause()
      }
    } else {
      this.run()
      if (this.opt.video) {
        this.player.start()
      }
    }
  }

  @Builder
  header() {
    Row({ space: 10 }) {
      Image(POSTERS[(this.scene + 1) % 3]).width(42).height(42).borderRadius(21).objectFit(ImageFit.Cover)
        .border({ width: 1.5, color: Color.White })
      Column({ space: 2 }) {
        Text('远方放映室').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Color.White)
        Text(PLACES[this.scene]).fontSize(12).fontColor('#E5FFFFFF')
      }.alignItems(HorizontalAlign.Start)
      Blank()
      Text(this.paused ? '已暂停' : (this.opt.video ? '视频' : '静帧'))
        .fontColor('#102920').fontSize(12).fontWeight(FontWeight.Medium)
        .padding({ left: 10, right: 10, top: 4, bottom: 4 }).backgroundColor('#83F0D2').borderRadius(7)
    }.width('100%')
    Text(TITLES[this.scene]).fontSize(23).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 17 })
  }

  @Builder
  controls() {
    Slider({ min: 0, max: this.opt.nodes, step: 1, value: this.opt.dirty })
      .selectedColor('#83F0D2').trackColor('#66FFFFFF').blockColor(Color.White)
      .accessibilityText('每次更新量')
      .onChange((value: number) => {
        if (value !== this.opt.dirty) {
          this.opt.dirty = value
          this.work!.setDirty(value, this.opt.spread)
          hilog.info(0, TAG, 'TUNE dirty=%{public}d', value)
        }
      })
    Row({ space: 10 }) {
      Button(this.paused ? '继续' : '暂停').height(43).fontSize(15)
        .backgroundColor('#F0FFFFFF').fontColor('#151922').onClick(() => this.pause())
      Row({ space: 9 }) {
        Image($r('app.media.tune')).width(20).height(20)
        Text(`更新 ${this.opt.dirty}/${this.opt.nodes} · ${this.opt.hz} Hz`)
          .fontSize(14).fontColor(Color.White).fontWeight(FontWeight.Medium)
      }.height(43).layoutWeight(1).justifyContent(FlexAlign.Center).borderRadius(24)
      .backgroundColor('#32FFFFFF').accessibilityText('调整刷新负载')
      .onClick(() => {
        this.sync.stop()
        this.playing = false
        this.settings = true
      })
    }.width('100%').margin({ top: 5 })
  }

  build() {
    if (!this.work) {
      Text('启动参数无效，请查看 FeedBench 日志')
    } else if (this.settings) {
      LoadPanel({ options: this.opt, start: () => {
        this.work = new Workload(this.opt)
        this.videoError = false
        this.settings = false
        this.paused = false
        this.run()
      } })
    } else {
      Stack() {
        if (this.opt.video && !this.videoError) {
          Video({ src: CLIPS[this.scene], controller: this.player })
            .objectFit(ImageFit.Cover).autoPlay(!this.paused).controls(false).loop(true).muted(true)
            .width('100%').height('100%')
            .onStart(() => {
              this.playing = true
              hilog.info(0, TAG, 'PLAY clip=%{public}d', this.scene)
            })
            .onFinish(() => hilog.info(0, TAG, 'END clip=%{public}d', this.scene))
            .onError(() => {
              this.videoError = true
              hilog.error(0, TAG, 'VIDEO_ERROR clip=%{public}d', this.scene)
            })
        } else if (!this.opt.video) {
          Image(POSTERS[this.scene]).objectFit(ImageFit.Cover).width('100%').height('100%')
        }
        Column() {
          this.header()
          Reactions({ work: this.work, mixed: this.opt.mixed }).layoutWeight(1)
          this.controls()
        }
        .width('100%').height('100%').alignItems(HorizontalAlign.Start)
        .padding({ top: 29, bottom: 24, left: 20, right: 20 })
        .linearGradient({ angle: 180, colors: [['#99040F1A', 0], ['#00040F1A', 0.36],
          ['#11040F1A', 0.55], ['#F508101C', 1]] })
        if (this.videoError) {
          Text('视频播放失败').fontColor(Color.White).backgroundColor('#B42539').padding(12)
        }
      }.width('100%').height('100%').backgroundColor('#101620')
      .gesture(PanGesture({ direction: PanDirection.Vertical, distance: 35 })
        .onActionEnd((event: GestureEvent) => {
          this.videoError = false
          hilog.info(0, TAG, 'SWIPE')
          this.scene = (this.scene + (event.offsetY < 0 ? 1 : 2)) % CLIPS.length
        }))
    }
  }
}
