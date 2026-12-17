import { BARS, CHAT, Leaf, Workload } from './Workload'

export const NAMES: string[] = ['浅蓝', '山野电台', '小北', '风来', 'Momo', '以南', '失眠鲸鱼', '阿城']
export const LINES: string[] = ['刚刚进来，赶上了！', '这个光线好美', '感觉时间都慢下来了', '想在这里多待一会', '今天也来打卡啦',
  '好安静', '随手截一张都是壁纸', '手机拍的吗？', '在这里等天亮', '这个机位选得好', '太治愈了', '下次一起去吧']
const INKS: string[] = ['#A9F5DD', '#FFD597', '#C9D9FF', '#FFBAA9']

@ComponentV2
export struct Reactions {
  @Require @Param work: Workload
  @Require @Param mixed: number
  private chats: Leaf[] = []
  private bars: Leaf[] = []
  private groups: Leaf[][] = []

  aboutToAppear(): void {
    const all = this.work.leaves
    this.chats = all.slice(0, CHAT)
    this.bars = all.slice(CHAT, CHAT + BARS)
    for (let i = CHAT + BARS; i < all.length; i += 32) {
      this.groups.push(all.slice(i, i + 32))
    }
  }

  @Builder
  chat(item: Leaf) {
    Text() {
      Span(NAMES[(item.id + (this.mixed ? Math.floor((item.step - item.id * 32) / 24) : 0)) % NAMES.length] + '  ')
        .fontColor(INKS[item.id % INKS.length]).fontWeight(FontWeight.Medium)
      Span(LINES[(item.id + (this.mixed ? Math.floor((item.step - item.id * 32) / 24) : 0)) % LINES.length])
    }
    .fontSize(14).fontColor(Color.White).maxLines(1)
    .backgroundColor('#700F1721').borderRadius(16).padding({ left: 11, right: 11, top: 6, bottom: 6 })
    .opacity(item.alpha())
  }

  @Builder
  liveChat(item: Leaf) {
    Row({ space: 6 }) {
      Text('Lv.' + (10 + item.step % 60)).fontSize(10).fontColor('#172031')
        .fontWeight(FontWeight.Bold).backgroundColor(INKS[item.id % 4])
        .padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(5)
      Text() {
        Span(NAMES[(item.id + Math.floor((item.step - item.id * 37) / 12)) % NAMES.length] + '  ')
          .fontColor(INKS[item.id % 4]).fontWeight(FontWeight.Medium)
        Span(LINES[(item.id + Math.floor((item.step - item.id * 37) / 12)) % LINES.length])
      }.fontColor(Color.White).fontSize(13).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding({ left: 7, right: 11, top: 6, bottom: 6 }).borderRadius(16)
    .backgroundColor('#940F1721').opacity(0.6 + 0.4 * item.alpha())
  }

  // A single gift owns a stable set of draw nodes. Only its step drives their changes.
  @Builder
  sparkle(item: Leaf) {
    Stack() {
      Row().width('100%').height('100%').borderRadius(10)
        .radialGradient({ center: ['50%', '50%'], radius: '50%',
          colors: [[INKS[item.id % 4], 0], ['#00FFFFFF', 1]] })
        .opacity(item.alpha() * 0.18)
      Row().height(1).width(2 + 5 * item.alpha()).borderRadius(1).backgroundColor('#44FFFFFF')
      Row().width(1).height(3 + 6 * item.alpha()).borderRadius(1).backgroundColor('#45' + INKS[item.id % 4].slice(1))
      Row().width(2).height(2).borderRadius(1).backgroundColor('#6AFFFFFF')
    }
    .width(9 + item.id % 7).height(9 + item.id % 7)
    .position({ x: (item.id * 73 % 1009) / 10.6 + '%', y: (item.id * 47 % 499) / 5.3 + '%' })
    .translate({ x: 6 * Math.sin(item.step / 9), y: 14 * Math.cos(item.step / 11) })
    .rotate({ angle: (item.step * 7) % 360 })
    .scale({ x: item.alpha(), y: item.alpha() })
  }

  @Builder
  reaction(item: Leaf) {
    if (this.mixed === 2 && item.id >= CHAT + BARS + 24) {
      this.sparkle(item)
    } else if (item.id < CHAT + BARS + 24) {
      Image($r('app.media.heart'))
        .fillColor(['#FF587B', '#FFAF86', '#FFF0CF', '#FF799C'][item.id % 4])
        .width(12 + item.id % 10).height(12 + item.id % 10)
        .rotate({ angle: item.id % 2 === 0 ? 14 : -12 })
        .translate({ x: -52 - (item.id * 23 % 53) + (this.mixed ? 7 * Math.sin(item.step * 0.18) : 0),
          y: -((this.mixed ? item.step : item.id * 37) % 97) * 2.95 })
        .opacity(item.alpha())
    } else {
      Row()
        .width(2 + item.id % 4).height(2 + item.id % 4)
        .borderRadius(3).backgroundColor(INKS[item.id % 4])
        .position({ x: (item.id * 73 % 1009) / 10.2 + '%', y: (item.id * 47 % 499) / 5 + '%' })
        .translate({ y: this.mixed * 15 * Math.cos(item.step / 6) })
        .opacity(item.alpha())
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomStart }) {
      ForEach(this.groups, (group: Leaf[]) => {
        Stack({ alignContent: Alignment.BottomEnd }) {
          ForEach(group, (item: Leaf) => {
            this.reaction(item)
          }, (item: Leaf) => item.id.toString())
        }
        .width('100%').height('100%')
      }, (group: Leaf[]) => group[0].id.toString())
      Column({ space: 6 }) {
        ForEach(this.chats, (item: Leaf) => {
          if (this.mixed === 2) {
            this.liveChat(item)
          } else {
            this.chat(item)
          }
        }, (item: Leaf) => item.id.toString())
      }.alignItems(HorizontalAlign.Start).constraintSize({ maxWidth: '74%' }).margin({ bottom: 40 })
      Row({ space: 3 }) {
        ForEach(this.bars, (item: Leaf) => {
          if (this.mixed === 2) {
            Row().width(3).height(4 + 18 * Math.abs(Math.sin(item.step * 0.35)))
              .linearGradient({ angle: 180, colors: [['#DCFFEF', 0], ['#50EAC7', 1]] })
              .borderRadius(2).opacity(item.alpha())
          } else {
            Row()
              .width(3).height(19).borderRadius(2).backgroundColor('#9FF5E5')
              .scale({ y: 0.25 + 0.75 * Math.abs(Math.sin((this.mixed ? item.step : item.id * 37) * 0.35)) })
              .opacity(item.alpha())
          }
        }, (item: Leaf) => item.id.toString())
      }.height(24)
    }.width('100%').height('100%')
  }
}
