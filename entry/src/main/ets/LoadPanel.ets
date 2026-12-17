import { MAX_N, Options } from './Workload'

const MINT = '#83F0D2'
const BASE = '#202732'
const COUNTS: number[] = [32, 64, 256, 512, 1024, 2048, MAX_N]

@ComponentV2
export struct LoadPanel {
  @Require @Param options: Options
  @Event start: () => void

  // Read the traced option inside each rendered control so sliders and shortcuts stay in sync.
  @Builder
  choices(labels: string[], selected: () => number, choose: (index: number) => void) {
    Row({ space: 5 }) {
      ForEach(labels, (label: string, index: number) => {
        Button(label, { type: ButtonType.Normal })
          .borderRadius(10).layoutWeight(1).height(38).padding(0)
          .fontWeight(FontWeight.Medium).fontSize(13)
          .backgroundColor(index === selected() ? MINT : BASE)
          .fontColor(index === selected() ? '#102920' : '#EDF1F6')
          .onClick(() => choose(index))
      }, (label: string) => label)
    }.width('100%')
  }

  @Builder
  label(name: string, value: () => string) {
    Row() {
      Text(name).fontColor('#C8D1DB').fontSize(14)
      Blank()
      Text(value()).fontColor(MINT).fontWeight(FontWeight.Medium).fontSize(16)
    }.width('100%').margin({ top: 7 })
  }

  @Builder
  adjust(name: string, value: () => number, min: number, max: () => number,
    set: (v: number) => void) {
    Row({ space: 4 }) {
      Button('−').height(34).width(36).padding(0).fontSize(20).backgroundColor(BASE)
        .accessibilityText('减少' + name).enabled(value() > min).onClick(() => set(value() - 1))
      Slider({ min: min, max: max(), step: 1, value: value() }).layoutWeight(1)
        .selectedColor(MINT).trackColor('#37414D').blockColor(Color.White)
        .accessibilityText(name).onChange((v: number) => set(v))
      Button('+').height(34).width(36).padding(0).fontSize(20).backgroundColor(BASE)
        .accessibilityText('增加' + name).enabled(value() < max()).onClick(() => set(value() + 1))
    }.width('100%')
  }

  private setNodes(count: number): void {
    this.options.nodes = count
    this.options.dirty = Math.min(count, this.options.dirty)
  }

  build() {
    Scroll() {
      Column({ space: 6 }) {
        Row() {
          Text('刷新负载').fontSize(25).fontColor(Color.White).fontWeight(FontWeight.Bold)
          Blank()
          Button('极限压力').fontSize(14).height(35).backgroundColor('#472A28').fontColor('#FFB28F')
            .onClick(() => {
              this.options.nodes = MAX_N
              this.options.dirty = MAX_N
              this.options.hz = 60
              this.options.spread = 1
              this.options.mixed = 2
              this.options.video = 1
            })
        }.width('100%')
        this.label('可更新节点', () => this.options.nodes.toString())
        this.adjust('节点数', () => this.options.nodes, 1, () => MAX_N, (v: number) => this.setNodes(v))
        this.choices(COUNTS.map((n: number) => n.toString()), () => COUNTS.indexOf(this.options.nodes),
          (i: number) => this.setNodes(COUNTS[i]))
        this.label('每次更新', () => `${this.options.dirty} / ${this.options.nodes}`)
        this.adjust('更新量', () => this.options.dirty, 0, () => this.options.nodes, (v: number) => this.options.dirty = v)
        this.choices(['静止', '1 个', '1/8', '一半', '全部'],
          () => [0, 1, Math.round(this.options.nodes / 8), Math.round(this.options.nodes / 2), this.options.nodes].indexOf(this.options.dirty),
          (i: number) => {
            this.options.dirty = [0, 1, Math.round(this.options.nodes / 8), Math.round(this.options.nodes / 2), this.options.nodes][i]
          })
        this.label('目标频率', () => this.options.hz + ' Hz')
        this.adjust('频率', () => this.options.hz, 1, () => 60, (v: number) => this.options.hz = v)
        this.label('节点分布', () => '')
        this.choices(['连续', '分散'], () => this.options.spread, (i: number) => this.options.spread = i)
        this.label('更新内容', () => '')
        this.choices(['透明度', '混合动效', '直播特效'], () => this.options.mixed, (i: number) => this.options.mixed = i)
        this.label('背景', () => '')
        this.choices(['静帧', '循环视频'], () => this.options.video, (i: number) => this.options.video = i)
        Button('开始测试').fontSize(17).fontColor('#102920').backgroundColor(MINT).height(49).width('100%')
          .margin({ top: 18 }).onClick(() => this.start())
      }
      .alignItems(HorizontalAlign.Start).width('100%').constraintSize({ maxWidth: 540 })
      .padding({ top: 30, bottom: 26, left: 22, right: 22 })
    }.width('100%').height('100%').backgroundColor('#10151E')
  }
}
