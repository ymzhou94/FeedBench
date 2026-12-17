import { hilog } from '@kit.PerformanceAnalysisKit'

export const TAG = 'FeedBench'
export const MAX_N = 4096
export const CHAT = 5
export const BARS = 35

@ObservedV2
export class Options {
  @Trace nodes: number = 1024
  @Trace dirty: number = 128
  @Trace hz: number = 60
  @Trace spread: number = 1
  @Trace mixed: number = 2
  @Trace video: number = 1

  constructor() {
    const p = AppStorage.get<Record<string, number>>('options')!
    this.nodes = p.nodes ?? this.nodes
    this.dirty = p.dirty ?? Math.min(this.dirty, this.nodes)
    this.hz = p.hz ?? this.hz
    this.spread = p.spread ?? this.spread
    this.mixed = p.mixed ?? this.mixed
    this.video = p.video ?? this.video
  }

  valid(): boolean {
    return [this.nodes, this.dirty, this.hz].every((v: number) => Number.isInteger(v)) &&
      this.nodes > 0 && this.nodes <= MAX_N && this.dirty >= 0 && this.dirty <= this.nodes &&
      this.hz > 0 && this.hz <= 60 && [0, 1, 2].includes(this.mixed) &&
      [this.spread, this.video].every((v: number) => v === 0 || v === 1)
  }

  describe(): string {
    return `nodes=${this.nodes} dirty=${this.dirty} hz=${this.hz} spread=${this.spread} mixed=${this.mixed} video=${this.video}`
  }
}

@ObservedV2
export class Leaf {
  id: number
  @Trace step: number = 0

  constructor(id: number) {
    this.id = id
    this.step = id * 37
  }

  // Adjacent steps always have different alpha, including at the turning points.
  alpha(): number {
    return 0.52 + Math.abs(this.step % 32 - 16) * 0.03
  }
}

export class Workload {
  leaves: Leaf[] = []
  offsets: number[] = []
  ticks: number = 0
  private cursor: number = 0

  constructor(opt: Options) {
    for (let i = 0; i < opt.nodes; i++) {
      this.leaves.push(new Leaf(i))
    }
    this.setDirty(opt.dirty, opt.spread)
    hilog.info(0, TAG, 'READY %{public}s', opt.describe())
  }

  setDirty(count: number, spread: number): void {
    this.offsets.length = count
    for (let i = 0; i < count; i++) {
      this.offsets[i] = spread ? Math.floor(i * this.leaves.length / count) : i
    }
  }

  advance(): void {
    const n = this.leaves.length
    for (let i = 0; i < this.offsets.length; i++) {
      this.leaves[(this.cursor + this.offsets[i]) % n].step++
    }
    this.cursor = (this.cursor + 1) % n
    this.ticks++
  }
}
