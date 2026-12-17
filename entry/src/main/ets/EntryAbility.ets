import { UIAbility, Want } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

export default class EntryAbility extends UIAbility {
  onCreate(want: Want): void {
    AppStorage.setOrCreate('options', want.parameters ?? {})
  }

  async onWindowStageCreate(stage: window.WindowStage): Promise<void> {
    try {
      const win = stage.getMainWindowSync()
      await win.setWindowKeepScreenOn(true)
      await win.setWindowLayoutFullScreen(true)
      await win.setWindowSystemBarEnable([])
      await stage.loadContent('pages/Index')
    } catch (e) {
      hilog.error(0, 'FeedBench', 'Window setup failed %{public}s', JSON.stringify(e))
    }
  }
}
