/**
 * RecyclerView 示例页面
 * 对应 Android 项目的 RecyclerViewActivity
 * 展示在列表中使用 VR 播放器的示例
 * 注意：当前 HarmonyOS 项目暂不支持位图纹理，此页面为框架预留
 */

import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';

@Entry
@Component
struct RecyclerViewDemoPage {
  @State feedList: FeedModel[] = [];

  aboutToAppear() {
    // 初始化模拟数据
    this.initMockData();
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Button('返回')
          .onClick(() => {
            router.back();
          })
          .backgroundColor('#FFFFFF')
          .opacity(0.8)

        Text('RecyclerView Demo')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(50)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#F5F5F5')

      // 列表
      List() {
        ForEach(this.feedList, (item: FeedModel, index: number) => {
          ListItem() {
            if (item.type === 0) {
              // VR 内容项
              this.buildVRItem(item, index)
            } else {
              // 文本项
              this.buildTextItem(item, index)
            }
          }
        }, (item: FeedModel, index: number) => `${item.type}-${index}`)
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  @Builder
  buildVRItem(item: FeedModel, index: number) {
    Column() {
      Text(`VR Item ${index + 1}`)
        .fontSize(14)
        .fontColor('#666666')
        .padding(8)

      // VR 播放器占位
      Stack() {
        // 占位背景
        Column() {
          Text('VR 播放器')
            .fontSize(16)
            .fontColor('#FFFFFF')
        }
        .width('100%')
        .height(200)
        .backgroundColor('#CCCCCC')
        .justifyContent(FlexAlign.Center)

        // 提示信息
        Text('位图播放功能暂未实现')
          .fontSize(12)
          .fontColor('#666666')
          .padding(8)
          .backgroundColor('#FFFFFF')
          .opacity(0.9)
          .borderRadius(4)
      }
      .width('100%')
      .height(200)
      .margin({ bottom: 8 })
    }
    .width('100%')
    .backgroundColor('#F9F9F9')
    .margin({ bottom: 8 })
  }

  @Builder
  buildTextItem(item: FeedModel, index: number) {
    Column() {
      Text(`Text Item ${index + 1}`)
        .fontSize(16)
        .padding(16)
        .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .margin({ bottom: 8 })
  }

  private initMockData() {
    // 创建模拟数据
    const mockUrls = [
      'https://example.com/image1.jpg',
      'https://example.com/image2.jpg'
    ];

    for (let i = 0; i < 20; i++) {
      const type = Math.random() > 0.3 ? 0 : 1; // 70% VR 内容，30% 文本内容
      const url = mockUrls[Math.floor(Math.random() * mockUrls.length)];
      this.feedList.push({
        type: type,
        url: url
      });
    }
  }
}

/**
 * Feed 数据模型
 */
interface FeedModel {
  type: number; // 0: VR 内容, 1: 文本内容
  url: string;
}

