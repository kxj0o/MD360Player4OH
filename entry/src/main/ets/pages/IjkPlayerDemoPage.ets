/**
 * IjkPlayer 示例页面
 * 对应 Android 项目的 IjkPlayerDemoActivity
 * 注意：HarmonyOS 使用 AVPlayer 而不是 IjkPlayer，此页面展示类似的视频播放功能
 */

import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';

@Entry
@Component
struct IjkPlayerDemoPage {
  @State videoUrl: string = '';

  aboutToAppear() {
    // 从路由参数获取视频 URL
    const params = router.getParams() as Record<string, Object>;
    if (params && params['videoUrl']) {
      this.videoUrl = params['videoUrl'] as string;
      console.log('IjkPlayerDemoPage: Got videoUrl from params:', this.videoUrl);
    }
  }

  build() {
    Stack() {
      // 视频播放区域（占位）
      Column() {
        Text('IjkPlayer 示例')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        Text('注意：HarmonyOS 使用 AVPlayer 而不是 IjkPlayer')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 10 })

        if (this.videoUrl) {
          Text('视频 URL:')
            .fontSize(14)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Text(this.videoUrl)
            .fontSize(12)
            .fontColor('#333333')
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('90%')
            .padding(12)
            .backgroundColor('#F5F5F5')
            .borderRadius(4)
            .margin({ bottom: 20 })
        }

        Text('功能说明：\n' +
             '1. Android 版本使用 IjkPlayer 播放视频\n' +
             '2. HarmonyOS 版本使用 AVPlayer 播放视频\n' +
             '3. 实际播放功能请使用 VideoPlayerPage')
          .fontSize(12)
          .fontColor('#666666')
          .textAlign(TextAlign.Start)
          .width('90%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#F5F5F5')

      // 返回按钮
      Button('返回')
        .onClick(() => {
          router.back();
        })
        .position({ x: 20, y: 50 })
        .zIndex(100)
        .backgroundColor('#FFFFFF')
        .opacity(0.8)

      // 跳转到视频播放页面按钮
      Button('使用 AVPlayer 播放')
        .onClick(() => {
          if (this.videoUrl) {
            router.pushUrl({
              url: 'pages/VideoPlayerPage',
              params: {
                videoUrl: this.videoUrl
              }
            }).catch((error: Error) => {
              console.error('Failed to navigate to VideoPlayerPage:', error);
              promptAction.showToast({
                message: '跳转失败: ' + error.message,
                duration: 2000
              });
            });
          } else {
            promptAction.showToast({
              message: '没有视频 URL',
              duration: 2000
            });
          }
        })
        .position({ x: '50%', y: '80%' })
        .zIndex(100)
        .translate({ x: -75, y: -25 })
    }
    .height('100%')
    .width('100%')
  }
}

