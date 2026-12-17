import { hilog } from '@kit.PerformanceAnalysisKit'
import { PlaybackBadge } from './PlaybackBadge'
import { Post } from './Feed'
import { LINES } from './Reactions'
import { TAG } from './Workload'

@ComponentV2
export struct FeedCard {
  @Require @Param post: Post
  @Require @Param index: number
  @Require @Param count: number
  @Require @Param active: boolean
  @Require @Param paused: boolean
  @Require @Param browsing: boolean
  @Require @Param controller: VideoController
  @Event started: (id: number) => void
  @Event open: (name: string) => void
  @Local failed: boolean = false
  @Local playing: boolean = false

  @Builder
  rail() {
    Column({ space: 15 }) {
      Stack({ alignContent: Alignment.Bottom }) {
        Image(this.post.cover).width(45).height(45).objectFit(ImageFit.Cover)
          .borderRadius(24).border({ width: 2, color: Color.White }).margin({ bottom: 9 })
        Text(this.post.following ? '✓' : '+').fontSize(16).fontWeight(FontWeight.Bold)
          .fontColor(Color.White).textAlign(TextAlign.Center).width(20).height(20)
          .borderRadius(10).backgroundColor(this.post.following ? '#238974' : '#FF345D')
      }.width(54).onClick(() => this.post.following = !this.post.following)
      .accessibilityText((this.post.following ? '取消关注' : '关注') + this.post.author)
      Column({ space: 2 }) {
        Image($r('app.media.heart')).width(34).height(34)
          .fillColor(this.post.liked ? '#FF345D' : Color.White)
        Text((this.post.likes + (this.post.liked ? 1 : 0)).toString())
          .fontColor(Color.White).fontWeight(FontWeight.Medium).fontSize(12)
      }.width(54).onClick(() => this.post.liked = !this.post.liked)
      .accessibilityText(this.post.liked ? '取消点赞' : '点赞')
      Column({ space: 2 }) {
        Image($r('app.media.feed_comments')).width(33).height(33)
        Text(LINES.length.toString()).fontColor(Color.White).fontWeight(FontWeight.Medium).fontSize(12)
      }.width(54).accessibilityText('评论').onClick(() => this.open('评论'))
      Column({ space: 2 }) {
        Image($r('app.media.feed_favorite')).width(34).height(34)
          .fillColor(this.post.saved ? '#FFD646' : Color.White)
        Text((this.post.saves + (this.post.saved ? 1 : 0)).toString())
          .fontColor(Color.White).fontWeight(FontWeight.Medium).fontSize(12)
      }.width(54).onClick(() => this.post.saved = !this.post.saved)
      .accessibilityText(this.post.saved ? '取消收藏' : '收藏作品')
      Column({ space: 2 }) {
        Image($r('app.media.feed_stack')).width(30).height(30)
        Text(`${this.index + 1}/${this.count}`).fontSize(12).fontColor(Color.White).fontWeight(FontWeight.Medium)
      }.width(54).accessibilityText('选集').onClick(() => this.open('全部作品'))
    }
  }

  @Builder
  caption() {
    Row({ space: 10 }) {
      Column({ space: 6 }) {
        Text('@' + this.post.author).fontWeight(FontWeight.Bold).fontSize(18).fontColor(Color.White)
        Text() {
          Span(this.post.title)
          Span('  #' + this.post.tag).fontWeight(FontWeight.Medium).fontColor('#FFF2CB')
        }.fontSize(15).lineHeight(21).maxLines(2).fontColor(Color.White)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (this.browsing && this.active && !this.paused && this.playing) {
        PlaybackBadge({ postId: this.post.id })
      }
    }.width('100%').padding({ left: 16, right: 14, top: 10 })
    .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Stack() {
      if (this.active) {
        Video({ src: this.post.video, previewUri: this.post.cover, controller: this.controller })
          .objectFit(ImageFit.Cover).autoPlay(!this.paused).controls(false).loop(true).muted(true)
          .width('100%').height('100%').hitTestBehavior(HitTestMode.None)
          .onPrepared((info: PreparedInfo) => {
            this.post.duration = info.duration
            this.post.elapsed = 0
            this.post.progress = 0
            this.failed = false
          })
          .onStart(() => {
            this.playing = true
            this.started(this.post.id)
            hilog.info(0, TAG, 'PLAY clip=%{public}d', this.post.id)
          })
          .onUpdate((info: PlaybackInfo) => {
            this.post.elapsed = info.time
            this.post.progress = info.time
          })
          .onFinish(() => hilog.info(0, TAG, 'END clip=%{public}d', this.post.id))
          .onError(() => {
            this.failed = true
            hilog.error(0, TAG, 'VIDEO_ERROR clip=%{public}d', this.post.id)
          })
          .onDisAppear(() => this.playing = false)
      } else {
        Image(this.post.cover).objectFit(ImageFit.Cover).width('100%').height('100%')
      }
      Column() {
        Blank()
        Row() {
          Blank()
          this.rail()
        }.width('100%').padding({ right: 5 })
        this.caption()
      }.width('100%').height('100%').padding({ bottom: 113 })
      .linearGradient({ angle: 180, colors: [['#9A050914', 0], ['#00050914', 0.24],
        ['#08050914', 0.46], ['#A6080B13', 0.73], ['#FF07080D', 0.96]] })
      if (this.failed && this.active) {
        Text('视频播放失败').fontColor(Color.White).backgroundColor('#B42539').padding(12)
      }
    }.width('100%').height('100%')
  }
}
