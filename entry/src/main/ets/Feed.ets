@ObservedV2
export class Post {
  @Trace elapsed: number = 0
  @Trace progress: number = 0
  @Trace duration: number = 0
  @Trace liked: boolean = false
  @Trace saved: boolean = false
  @Trace following: boolean = false

  readonly id: number
  readonly cover: Resource
  readonly video: Resource
  readonly channel: string
  readonly author: string
  readonly title: string
  readonly tag: string
  readonly likes: number
  readonly saves: number
  readonly waveStart?: number

  constructor(id: number, cover: Resource, video: Resource, channel: string, author: string,
    title: string, tag: string, likes: number, saves: number, waveStart?: number) {
    this.id = id
    this.cover = cover
    this.video = video
    this.channel = channel
    this.author = author
    this.title = title
    this.tag = tag
    this.likes = likes
    this.saves = saves
    this.waveStart = waveStart
  }
}

export const POSTS: Post[] = [
  new Post(0, $r('app.media.coast'), $rawfile('coast.mp4'), '海岸', '远方放映室',
    '海平线上的第一束光', '日出', 18375, 927, 0),
  new Post(1, $r('app.media.summit'), $rawfile('summit.mp4'), '山野', '山野电台',
    '等云散开，雪山就醒了', '云海', 3971, 246),
  new Post(2, $r('app.media.city'), $rawfile('city.mp4'), '城市', '阿城夜游',
    '城市醒着的夜晚', '夜航', 25931, 1462, 0),
  new Post(3, $r('app.media.balloon'), $rawfile('balloon.mp4'), '山野', '小北的旅行',
    '清晨六点，和热气球一起出发', '飞行日记', 8376, 537, 5),
  new Post(4, $r('app.media.beacon'), $rawfile('beacon.mp4'), '海岸', '灯塔来信',
    '入夜之前，海边亮起一盏灯', '守望', 7263, 421, 0),
  new Post(5, $r('app.media.viaduct'), $rawfile('viaduct.mp4'), '城市', '渡口摄影社',
    '坐上穿过晚霞的那班车', '城市轨道', 32514, 2176, 0),
  new Post(6, $r('app.media.boreal'), $rawfile('boreal.mp4'), '山野', '北境漫游',
    '在湖面上看见了第二片极光', '追光', 42963, 3138),
  new Post(7, $r('app.media.regatta'), $rawfile('regatta.mp4'), '海岸', '风帆公社',
    '今天的风刚好够出海', '扬帆', 5852, 334, 0),
  new Post(8, $r('app.media.rain'), $rawfile('rain.mp4'), '城市', '檐下听雨',
    '下雨的晚上，适合靠窗坐坐', '雨夜', 9532, 1147, 0),
  new Post(9, $r('app.media.turbines'), $rawfile('turbines.mp4'), '山野', '青禾手记',
    '风吹过山脊，叶片转过一圈', '初夏', 15432, 826),
  new Post(10, $r('app.media.lagoon'), $rawfile('lagoon.mp4'), '海岸', '岛上日历',
    '把今天的落日装进口袋', '热带海湾', 8317, 619, 0),
  new Post(11, $r('app.media.festival'), $rawfile('festival.mp4'), '城市', '江畔拾光',
    '江对岸的烟花开了', '花火大会', 56321, 4250, 0),
  new Post(12, $r('app.media.snowfall'), $rawfile('snowfall.mp4'), '山野', '白桦小屋',
    '第一场雪，落在松针上', '听雪', 6924, 319),
  new Post(13, $r('app.media.gate'), $rawfile('gate.mp4'), '海岸', '阿遥的镜头',
    '潮水漫过鸟居，太阳正好落下', '晚霞', 22639, 1930, 0),
  new Post(14, $r('app.media.runway'), $rawfile('runway.mp4'), '城市', '航站楼旁',
    '晚班飞机从头顶飞过', '起飞', 3751, 296, 0),
  new Post(15, $r('app.media.camp'), $rawfile('camp.mp4'), '山野', '萤火营地',
    '关掉手电，等萤火虫出现', '露营', 12845, 782),
  new Post(16, $r('app.media.cliffs'), $rawfile('cliffs.mp4'), '海岸', '礁石上的风',
    '跟着海鸟穿过这片礁石', '海风', 6912, 351, 0),
  new Post(17, $r('app.media.rail'), $rawfile('rail.mp4'), '城市', '慢车日记',
    '窗外是橘子汽水色的黄昏', '下班路上', 28356, 991, 0),
  new Post(18, $r('app.media.lanterns'), $rawfile('lanterns.mp4'), '山野', '谷雨灯会',
    '一盏盏灯飞过山谷', '许愿', 51984, 2484),
  new Post(19, $r('app.media.tide'), $rawfile('tide.mp4'), '海岸', '听潮的人',
    '今晚的月光落在了水里', '月色', 12631, 827, 0)
]

export const CHANNELS: string[] = ['海岸', '山野', '城市', '推荐']
