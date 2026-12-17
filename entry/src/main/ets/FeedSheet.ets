import { Post, POSTS } from './Feed'
import { LINES, NAMES } from './Reactions'

@ComponentV2
export struct FeedSheet {
  @Require @Param title: string
  @Require @Param post: Post
  @Event select: (post: Post) => void
  @Event close: () => void
  @Local query: string = ''

  @Computed
  get results(): Post[] {
    if (this.title === '收藏') {
      return POSTS.filter((item: Post) => item.saved)
    }
    if (this.title === '关注') {
      return POSTS.filter((item: Post) => item.following)
    }
    return POSTS.filter((item: Post) =>
      (item.author + item.title + item.tag + item.channel).includes(this.query.trim()))
  }

  @Builder
  comments() {
    List({ space: 18 }) {
      Repeat(LINES).each((row: RepeatItem<string>) => {
        ListItem() {
          Row({ space: 12 }) {
            Image(POSTS[(row.index + 3 + this.post.id) % POSTS.length].cover).width(36).height(36).borderRadius(18)
              .objectFit(ImageFit.Cover)
            Column({ space: 4 }) {
              Text(NAMES[(row.index + this.post.id) % NAMES.length]).fontSize(13).fontColor('#ADB1BB')
              Text(row.item).fontSize(15).fontColor(Color.White)
            }.alignItems(HorizontalAlign.Start)
          }
        }
      }).key((line: string) => line).virtualScroll()
    }.layoutWeight(1).width('100%')
  }

  @Builder
  videos() {
    if (this.title === '搜索') {
      Search({ placeholder: '搜索标题、作者或话题', value: this.query })
        .backgroundColor('#303138').fontColor(Color.White)
        .onChange((q: string) => this.query = q)
    }
    if (this.results.length === 0) {
      Text(this.title === '搜索' ? '没有匹配的作品' : '还没有' + this.title + '的作品')
        .fontSize(15).fontColor('#BDC1C9').layoutWeight(1)
    } else {
      List({ space: 12 }) {
        Repeat(this.results).each((row: RepeatItem<Post>) => {
          ListItem() {
            Row({ space: 13 }) {
              Image(row.item.cover).objectFit(ImageFit.Cover).width(48).height(65).borderRadius(7)
              Column({ space: 6 }) {
                Text(row.item.title).fontSize(15).fontColor(this.post.id === row.item.id ? '#83F0D2' : Color.White)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('@' + row.item.author).fontSize(13).fontColor('#B3B7C1')
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Text((row.item.id + 1).toString().padStart(2, '0')).fontSize(14).fontColor('#A7A8AE')
            }.width('100%').onClick(() => this.select(row.item))
          }
        }).key((item: Post) => item.id.toString()).virtualScroll()
      }.layoutWeight(1).width('100%')
    }
  }

  build() {
    Column() {
      Row().width('100%').layoutWeight(1).onClick(() => this.close())
      Column({ space: 14 }) {
        Row() {
          Text(this.title === '评论' ? LINES.length + ' 条评论' : this.title)
            .fontColor(Color.White).fontSize(18).fontWeight(FontWeight.Bold)
          Blank()
          Image($r('app.media.feed_close')).width(38).height(38).padding(9)
            .accessibilityText('关闭').onClick(() => this.close())
        }.width('100%')
        if (this.title === '评论') {
          this.comments()
        } else {
          this.videos()
        }
      }.width('100%').height('66%').backgroundColor('#1B1C22')
      .borderRadius({ topLeft: 22, topRight: 22 }).padding({ top: 12, bottom: 24, left: 18, right: 18 })
    }.width('100%').height('100%').backgroundColor('#66000000')
  }
}
