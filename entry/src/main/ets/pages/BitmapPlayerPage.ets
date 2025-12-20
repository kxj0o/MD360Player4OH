/**
 * 位图播放页面
 * 对应 Android 项目的 BitmapPlayerActivity
 * 用于播放 360 度全景图片
 * 注意：当前 HarmonyOS 项目暂不支持位图纹理，此页面为框架预留
 */

import { MDVRLibrary, IBitmapProvider, Context } from 'vrlib';
import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { MD360BitmapTexture } from 'vrlib';

@Entry
@Component
struct BitmapPlayerPage {
  private vrLibrary: MDVRLibrary | null = null;
  private xComponentController: XComponentController = new XComponentController();
  @State imageUrl: string = ''; // 从路由参数获取的图片 URL

  aboutToAppear() {
    // 从路由参数获取图片 URL
    const params = router.getParams() as Record<string, Object>;
    if (params && params['imageUrl']) {
      this.imageUrl = params['imageUrl'] as string;
      console.log('BitmapPlayerPage: Got imageUrl from params:', this.imageUrl);
    }
  }

  build() {
    Stack() {
      XComponent({
        id: 'xcomponent',
        type: XComponentType.SURFACE,
        libraryname: 'md360player',
        controller: this.xComponentController
      })
        .onLoad(async () => {
          const surfaceId = this.xComponentController.getXComponentSurfaceId();
          await this.initVR(surfaceId);
        })
        .onDestroy(() => {
          this.vrLibrary?.onDestroy();
        })
        .width('100%')
        .height('100%')

      // 返回按钮
      Button('返回')
        .onClick(() => {
          router.back();
        })
        .position({ x: 20, y: 50 })
        .zIndex(100)
        .backgroundColor('#FFFFFF')
        .opacity(0.8)

      // 提示信息
      Column() {
        Text('位图播放功能暂未实现')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .padding(16)
          .backgroundColor('#80000000')
          .borderRadius(8)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .height('100%')
    .width('100%')
  }

  async initVR(surfaceId: string) {
    // TODO: 实现位图纹理加载
    // 当前 HarmonyOS 项目暂不支持位图纹理，需要等待 C++ 侧实现
    console.log('BitmapPlayerPage: initVR called, but bitmap texture is not implemented yet');
    
    // 显示提示
    promptAction.showToast({
      message: '位图播放功能暂未实现',
      duration: 2000
    });

    // 预留接口，等待实现
    // this.vrLibrary = MDVRLibrary.with(new Context())
    //   .displayMode(MDVRLibrary.DISPLAY_MODE_NORMAL)
    //   .interactiveMode(MDVRLibrary.INTERACTIVE_MODE_TOUCH)
    //   .asBitmap(new BitmapProvider(this.imageUrl))
    //   .build(this.xComponentController);
    
    // this.vrLibrary.onSurfaceReady(surfaceId);
  }
}

/**
 * 位图提供者（预留接口）
 */
class BitmapProvider implements IBitmapProvider {
  private imageUrl: string;

  constructor(imageUrl: string) {
    this.imageUrl = imageUrl;
  }

  onProvideBitmap(callback: MD360BitmapTexture.Callback): void {
    // TODO: 实现图片加载逻辑
    // 需要加载图片并调用 callback.texture(bitmap)
    console.log('BitmapProvider: onProvideBitmap called for:', this.imageUrl);
    console.log('BitmapProvider: Max texture size:', callback.getMaxTextureSize());
  }
}

