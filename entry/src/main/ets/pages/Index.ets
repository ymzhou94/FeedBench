import { displaySync } from '@kit.ArkGraphics2D'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Options, TAG, Workload } from '../Workload'
import { Reactions } from '../Reactions'
import { LoadPanel } from '../LoadPanel'
import { CHANNELS, POSTS, Post } from '../Feed'
import { FeedCard } from '../FeedCard'
import { FeedSheet } from '../FeedSheet'

@Entry
@ComponentV2
struct Index {
  private opt: Options = new Options()
  private sync: displaySync.DisplaySync = displaySync.create()
  private players: VideoController[] = POSTS.map(() => new VideoController())
  private playing: number = -1
  private epoch: number = -1
  private lastSlot: number = -1
  private report: number = 0
  @Local work?: Workload
  @Local settings: boolean = false
  @Local paused: boolean = false
  @Local feed: Post[] = POSTS
  @Local page: number = 0
  @Local channel: string = '推荐'
  @Local sheet: string = ''
  @Local browsing: boolean = AppStorage.get<Record<string, number>>('options')!.browse === 1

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
    if (this.browsing) {
      return
    }
    this.epoch = -1
    this.lastSlot = -1
    this.report = 0
    this.sync.start()
  }

  private frame(ns: number): void {
    // Let the video start before saturating the UI thread with large batches.
    if (this.opt.video && this.playing !== this.current.id) {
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
        this.players[this.current.id].pause()
      }
    } else {
      this.run()
      if (this.opt.video) {
        this.players[this.current.id].start()
      }
    }
  }

  @Computed
  get current(): Post {
    return this.feed[this.page]
  }

  private changeFeed(channel: string, index: number = 0): void {
    this.channel = channel
    this.feed = channel === '推荐' ? POSTS : POSTS.filter((post: Post) => post.channel === channel)
    this.page = index
    this.sheet = ''
    hilog.info(0, TAG, 'SWIPE clip=%{public}d', this.feed[index].id)
  }

  onBackPress(): boolean {
    if (this.sheet) {
      this.sheet = ''
      return true
    }
    return false
  }

  @Builder
  pages() {
    Swiper() {
      Repeat(this.feed).each((row: RepeatItem<Post>) => {
        FeedCard({
          post: row.item, index: row.index, count: this.feed.length, browsing: this.browsing,
          active: this.opt.video === 1 && row.index === this.page, paused: this.paused,
          controller: this.players[row.item.id],
          started: (id: number) => this.playing = id,
          open: (name: string) => this.sheet = name
        })
      }).key((post: Post) => post.id.toString()).virtualScroll()
    }
    .vertical(true).indicator(false).loop(true).duration(260).cachedCount(1).index(this.page)
    .width('100%').height('100%')
    .onChange((index: number) => {
      if (index !== this.page) {
        this.page = index
        hilog.info(0, TAG, 'SWIPE clip=%{public}d', this.feed[index].id)
      }
    })
  }

  @Builder
  header() {
    Row() {
      Image($r('app.media.feed_list')).width(42).height(42).padding(8)
        .accessibilityText('全部作品').onClick(() => this.sheet = '全部作品')
      Row() {
        ForEach(CHANNELS, (tab: string) => {
          Column({ space: 5 }) {
            Text(tab).fontSize(tab === this.channel ? 18 : 16)
              .fontWeight(tab === this.channel ? FontWeight.Bold : FontWeight.Medium)
              .fontColor(tab === this.channel ? Color.White : '#CCFFFFFF')
            Row().height(3).width(20).borderRadius(2)
              .backgroundColor(tab === this.channel ? Color.White : Color.Transparent)
          }.layoutWeight(1).height(44).justifyContent(FlexAlign.End).padding({ bottom: 3 })
          .onClick(() => this.changeFeed(tab))
        }, (tab: string) => tab)
      }.layoutWeight(1).constraintSize({ maxWidth: 318 })
      Image($r('app.media.feed_search')).width(42).height(42).padding(9)
        .accessibilityText('搜索作品').onClick(() => this.sheet = '搜索')
    }.width('100%').justifyContent(FlexAlign.SpaceBetween).padding({ left: 8, right: 8 })
  }

  private switchMode(browsing: boolean): void {
    if (this.browsing === browsing) {
      return
    }
    this.browsing = browsing
    hilog.info(0, TAG, 'MODE browse=%{public}d', browsing ? 1 : 0)
    if (browsing) {
      this.sync.stop()
    } else if (!this.paused) {
      this.run()
    }
  }

  @Builder
  controls() {
    Row({ space: 6 }) {
      if (!this.browsing) {
        Image($r('app.media.tune')).width(15).height(15)
        Text(`更新 ${this.opt.dirty}/${this.opt.nodes} · ${this.opt.hz} Hz`).fontSize(13).fontColor('#EEFFFFFF')
      } else if (this.opt.video) {
        Text(`00:${this.current.elapsed.toString().padStart(2, '0')} / 00:${this.current.duration.toString().padStart(2, '0')}`)
          .fontSize(13).fontColor('#EEFFFFFF')
      } else {
        Text('静帧').fontSize(13).fontColor(Color.White)
      }
      Blank()
      Row() {
        Text('浏览').fontSize(13).fontColor(this.browsing ? '#83F0D2' : '#ACADB3')
          .padding(6).onClick(() => this.switchMode(true))
        Text('压测').fontSize(13).fontColor(this.browsing ? '#ACADB3' : '#83F0D2')
          .padding(6).onClick(() => this.switchMode(false))
      }
    }.width('100%').padding({ left: 16, right: 12 }).height(31)
    if (this.browsing) {
      if (this.opt.video && this.current.duration > 0) {
        Slider({ min: 0, max: this.current.duration, step: 0.5, value: this.current.progress })
          .selectedColor(Color.White).trackColor('#61FFFFFF').blockColor(Color.White).height(25)
          .trackThickness(2).blockSize({ width: 9, height: 9 }).accessibilityText('视频进度')
          .onChange((value: number, mode: SliderChangeMode) => {
            if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
              this.players[this.current.id].setCurrentTime(value)
            }
          })
      } else {
        Row().height(25)
      }
    } else {
      Slider({ min: 0, max: this.opt.nodes, step: 1, value: this.opt.dirty })
        .selectedColor('#83F0D2').trackColor('#61FFFFFF').blockColor(Color.White).height(25)
        .trackThickness(3).blockSize({ width: 12, height: 12 })
        .accessibilityText('每次更新量')
        .onChange((value: number) => {
          if (value !== this.opt.dirty) {
            this.opt.dirty = value
            this.work!.setDirty(value, this.opt.spread)
            hilog.info(0, TAG, 'TUNE dirty=%{public}d', value)
          }
        })
    }
    Row() {
      Text('首页').fontWeight(FontWeight.Bold).fontSize(16).fontColor(Color.White)
        .layoutWeight(1).height(46).textAlign(TextAlign.Center).onClick(() => this.changeFeed('推荐'))
      Text('关注').fontSize(15).fontColor('#C9CBD2')
        .layoutWeight(1).height(46).textAlign(TextAlign.Center).onClick(() => this.sheet = '关注')
      Stack() {
        Row().height(31).width(40).borderRadius(10).backgroundColor('#36EFE3').translate({ x: -4 })
        Row().height(31).width(40).borderRadius(10).backgroundColor('#FF345D').translate({ x: 4 })
        Image(this.paused ? $r('app.media.feed_play') : $r('app.media.feed_pause'))
          .objectFit(ImageFit.Contain).width(40).height(31).padding(5).backgroundColor(Color.White).borderRadius(9)
      }.layoutWeight(1).height(46).onClick(() => this.pause()).accessibilityText(this.paused ? '继续' : '暂停')
      Text('收藏').fontSize(15).fontColor('#C9CBD2')
        .layoutWeight(1).height(46).textAlign(TextAlign.Center).onClick(() => this.sheet = '收藏')
      Text('负载').fontWeight(FontWeight.Medium).fontSize(15).fontColor('#83F0D2')
        .layoutWeight(1).height(46).textAlign(TextAlign.Center).accessibilityText('调整刷新负载')
        .onClick(() => {
          this.sync.stop()
          this.playing = -1
          this.settings = true
        })
    }.width('100%').backgroundColor('#08090B').padding({ top: 2, bottom: 15 })
  }

  build() {
    if (!this.work) {
      Text('启动参数无效，请查看 FeedBench 日志')
    } else if (this.settings) {
      LoadPanel({ options: this.opt, start: () => {
        this.work = new Workload(this.opt)
        this.browsing = false
        this.settings = false
        this.paused = false
        this.run()
      } })
    } else {
      Stack() {
        this.pages()
        Column() {
          this.header()
          if (this.browsing) {
            Blank().hitTestBehavior(HitTestMode.None)
          } else {
            Reactions({ work: this.work, mixed: this.opt.mixed }).layoutWeight(1)
              .padding({ left: 14, right: 12, top: 15, bottom: 65 }).hitTestBehavior(HitTestMode.None)
          }
          this.controls()
        }
        .width('100%').height('100%').padding({ top: 38 }).hitTestBehavior(HitTestMode.Transparent)
        if (this.sheet) {
          FeedSheet({ title: this.sheet, post: this.current, close: () => this.sheet = '',
            select: (post: Post) => this.changeFeed('推荐', post.id) })
        }
      }.width('100%').height('100%').backgroundColor('#101620')
    }
  }
}
