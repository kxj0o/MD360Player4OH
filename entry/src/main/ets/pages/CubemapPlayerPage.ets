/**
 * 立方体贴图播放页面
 * 对应 Android 项目的 CubemapPlayerActivity
 * 用于播放立方体贴图格式的 360 度全景
 * 注意：当前 HarmonyOS 项目暂不支持立方体贴图，此页面为框架预留
 */

import { MDVRLibrary, ICubemapProvider, Context } from 'vrlib';
import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { MD360CubemapTexture } from 'vrlib';

// MD360CubemapTextureCallback 接口定义（从 vrlib 内部导入）
// 由于该接口没有从 vrlib 主入口导出，我们需要使用接口定义
interface MD360CubemapTextureCallback {
  texture(bitmap: ESObject): void;
  getMaxTextureSize(): number;
}

@Entry
@Component
struct CubemapPlayerPage {
  private vrLibrary: MDVRLibrary | null = null;
  private xComponentController: XComponentController = new XComponentController();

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
        Text('立方体贴图功能暂未实现')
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
    // TODO: 实现立方体贴图加载
    // 当前 HarmonyOS 项目暂不支持立方体贴图，需要等待 C++ 侧实现
    console.log('CubemapPlayerPage: initVR called, but cubemap texture is not implemented yet');
    
    // 显示提示
    promptAction.showToast({
      message: '立方体贴图功能暂未实现',
      duration: 2000
    });

    // 预留接口，等待实现
    // this.vrLibrary = MDVRLibrary.with(new Context())
    //   .displayMode(MDVRLibrary.DISPLAY_MODE_NORMAL)
    //   .interactiveMode(MDVRLibrary.INTERACTIVE_MODE_TOUCH)
    //   .projectionMode(MDVRLibrary.PROJECTION_MODE_CUBE)
    //   .asCubemap(new CubemapProvider())
    //   .build(this.xComponentController);
    
    // this.vrLibrary.onSurfaceReady(surfaceId);
  }
}

/**
 * 立方体贴图提供者（预留接口）
 */
class CubemapProvider implements ICubemapProvider {
  onProvideCubemap(callback: MD360CubemapTextureCallback, cubeFace: number): void {
    // TODO: 实现立方体贴图加载逻辑
    // cubeFace 表示立方体的面：
    // MD360CubemapTexture.CUBE_FRONT, CUBE_BACK, CUBE_TOP, CUBE_BOTTOM, CUBE_LEFT, CUBE_RIGHT
    console.log('CubemapProvider: onProvideCubemap called for face:', cubeFace);
    console.log('CubemapProvider: Max texture size:', callback.getMaxTextureSize());
    // 需要加载对应面的图片并调用 callback.texture(bitmap)
  }

  onReady(): void {
    // TODO: 所有面加载完成后的回调
    console.log('CubemapProvider: All faces loaded');
  }
}

