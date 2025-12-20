import { MDVRLibrary, IOnSurfaceReadyCallback, Context } from 'vrlib';
import { media } from '@kit.MediaKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@ohos.base';

/**
 * 视频 Surface 准备回调实现类
 * 当 Surface 准备好时，创建视频播放器并连接到 Surface
 * 注意：在 HarmonyOS 中，我们需要从 C++ 侧获取 surfaceId，然后使用它连接 AVPlayer
 */
class VideoSurfaceCallback implements IOnSurfaceReadyCallback {
  private avPlayer: media.AVPlayer | null = null;
  private videoFilePath: string; // 本地文件路径或网络 URL
  private surfaceId: string | null = null;

  constructor(videoFilePath: string) {
    this.videoFilePath = videoFilePath;
  }

  onSurfaceReady(surface: Object): void {
    console.log('VideoSurfaceCallback: Surface ready');
    // 注意：这里的 surface 是占位对象
    // 实际的 surfaceId 需要从 C++ 侧获取
    // 我们会在 initVR 中通过其他方式获取 surfaceId
  }

  /**
   * 设置 surfaceId 并创建视频播放器
   * 这个方法应该在获取到 surfaceId 后调用
   * 
   * 注意：在 HarmonyOS 中，AVPlayer 连接 Surface 的正确顺序是：
   * 1. 创建 AVPlayer
   * 2. 设置 URL
   * 3. 调用 prepare()
   * 4. 等待 prepared 状态
   * 5. 在 prepared 状态回调中设置 surfaceId
   */
  async setSurfaceIdAndCreatePlayer(surfaceId: string): Promise<void> {
    console.log('VideoSurfaceCallback: setSurfaceIdAndCreatePlayer called with surfaceId:', surfaceId, 'type:', typeof surfaceId);
    
    // 验证 surfaceId 是否有效（不能为 0 或空）
    if (!surfaceId || surfaceId === '0' || surfaceId === '') {
      console.error('VideoSurfaceCallback: ✗ Invalid surfaceId:', surfaceId);
      return;
    }
    
    if (this.surfaceId === surfaceId) {
      console.log('VideoSurfaceCallback: surfaceId already set:', surfaceId);
      return; // 已经设置过了
    }
    
    this.surfaceId = surfaceId;
    console.log('VideoSurfaceCallback: ✓ Setting surfaceId and creating AVPlayer:', surfaceId);
    
    try {
      // 如果已经存在 AVPlayer，先释放
      if (this.avPlayer !== null) {
        this.avPlayer.release();
        this.avPlayer = null;
      }
      
      // 创建 AVPlayer（返回 Promise）
      this.avPlayer = await media.createAVPlayer();
      
      if (this.avPlayer === null) {
        console.error('Failed to create AVPlayer: returned null');
        return;
      }
      
      // 设置错误回调（在设置其他属性之前）
      this.avPlayer.on('error', (error: BusinessError) => {
        console.error('AVPlayer error:', JSON.stringify(error));
      });
      
      // 设置播放源（必须在 prepare 之前）
      // 如果是本地文件路径，使用 fd:// 协议
      let videoUrl: string = '';
      if (this.videoFilePath && this.videoFilePath.startsWith('/')) {
        // 本地文件路径，使用 fd:// 协议
        try {
          const file = await fs.open(this.videoFilePath);
          videoUrl = `fd://${file.fd}`;
          console.log('Index: Using local file with fd:// protocol:', videoUrl);
        } catch (error) {
          console.error('Index: Failed to open local file, using network URL:', error);
          // 如果打开失败，使用网络 URL
          videoUrl = 'https://vd3.bdstatic.com/mda-pdc2kmwtd2vxhiy4/cae_h264/1681502407203843413/mda-pdc2kmwtd2vxhiy4.mp4';
        }
      } else if (this.videoFilePath) {
        // 网络 URL
        videoUrl = this.videoFilePath;
      } else {
        // 如果没有文件路径，使用网络 URL 作为回退
        videoUrl = 'https://vd3.bdstatic.com/mda-pdc2kmwtd2vxhiy4/cae_h264/1681502407203843413/mda-pdc2kmwtd2vxhiy4.mp4';
      }
      
      // 设置状态变化回调（必须在设置 URL 之前）
      // 注意：AVPlayer 状态机流程：
      // 1. 创建 -> idle
      // 2. 设置 URL -> initialized（异步）
      // 3. 在 initialized 状态回调中设置 surfaceId，然后调用 prepare() -> prepared
      // 4. 在 prepared 状态回调中调用 play() -> playing
      // 重要：surfaceId 必须在 prepared 之前设置，最好在 initialized 状态设置
      this.avPlayer.on('stateChange', (state: string) => {
        console.log('AVPlayer state changed:', state);
        
        if (state === 'initialized' && this.avPlayer !== null) {
          // AVPlayer 已初始化，现在设置 surfaceId（必须在 prepare 之前）
          console.log('AVPlayer is initialized, setting surfaceId before prepare():', this.surfaceId);
          console.log('AVPlayer initialized, surfaceId type:', typeof this.surfaceId, 'value:', this.surfaceId);
          try {
            // 将 null 转换为 undefined，因为 AVPlayer.surfaceId 的类型是 string | undefined
            const surfaceIdToSet = this.surfaceId ?? undefined;
            console.log('AVPlayer: About to set surfaceId to:', surfaceIdToSet);
            this.avPlayer.surfaceId = surfaceIdToSet;
            console.log('AVPlayer surfaceId set successfully. Current surfaceId:', this.avPlayer.surfaceId);
            
            // 验证设置是否成功
            if (this.avPlayer.surfaceId === surfaceIdToSet) {
              console.log('AVPlayer: surfaceId verified successfully in initialized state');
            } else {
              console.warn('AVPlayer: surfaceId mismatch! Expected:', surfaceIdToSet, 'Got:', this.avPlayer.surfaceId);
            }
            
            // 设置 surfaceId 后，调用 prepare()
            console.log('AVPlayer: Calling prepare() after setting surfaceId');
            this.avPlayer.prepare();
          } catch (error) {
            console.error('Failed to set AVPlayer surfaceId in initialized state:', error);
            console.error('Error details:', JSON.stringify(error));
          }
        } else if (state === 'prepared' && this.avPlayer !== null) {
          // 视频准备完成，开始播放
          console.log('AVPlayer prepared, starting playback');
          console.log('AVPlayer prepared, current surfaceId:', this.avPlayer.surfaceId);
          try {
            this.avPlayer.play();
          } catch (error) {
            console.error('Failed to play AVPlayer:', error);
            console.error('Error details:', JSON.stringify(error));
          }
        } else if (state === 'playing') {
          console.log('AVPlayer is now playing');
          console.log('AVPlayer current surfaceId:', this.avPlayer?.surfaceId);
        } else if (state === 'error') {
          console.error('AVPlayer entered error state');
        } else if (state === 'idle') {
          console.log('AVPlayer is idle');
        } else if (state === 'stopped') {
          console.log('AVPlayer is stopped');
        }
      });
      
      // 设置播放源（设置 URL 会触发 initialized 状态）
      this.avPlayer.url = videoUrl;
      console.log('AVPlayer URL set to:', videoUrl);
      console.log('AVPlayer: Waiting for initialized state...');
      // 注意：不要在这里调用 prepare()，等待 initialized 状态回调
      
    } catch (error) {
      console.error('Failed to create AVPlayer:', error);
    }
  }

  release(): void {
    if (this.avPlayer) {
      this.avPlayer.release();
      this.avPlayer = null;
      console.log('AVPlayer released');
    }
  }
}

@Entry
@Component
struct Index {
  @State message: string = 'Hello World';
  private vrLibrary: MDVRLibrary | null = null;
  private xComponentController: XComponentController = new XComponentController();
  private videoCallback: VideoSurfaceCallback | null = null;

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
          // 释放视频播放器
          this.videoCallback?.release();
          this.vrLibrary?.onDestroy();
        })
        .width('100%')
        .height('100%')
    }
    .height('100%')
    .width('100%')
  }

  async initVR(surfaceId: string) {
    // 使用 rawfile 目录下的视频文件
    // 文件路径：entry/src/main/resources/rawfile/test360video.mp4
    let videoFilePath: string = '';
    
    try {
      // 获取应用上下文
      // 在 @Component 中，使用 getContext() 获取 UIAbilityContext
      const context = getContext() as common.UIAbilityContext;
      const resourceManager = context.resourceManager;
      
      // 从 rawfile 读取视频文件
      const rawFile = await resourceManager.getRawFileContent('test360video.mp4');
      
      // 获取应用文件目录
      const filesDir = context.filesDir;
      const targetPath = `${filesDir}/test360video.mp4`;
      
      // 将 rawfile 内容写入应用文件目录
      const writeFile = fs.openSync(targetPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
      fs.writeSync(writeFile.fd, rawFile.buffer);
      fs.closeSync(writeFile);
      
      // 保存文件路径，稍后在创建 AVPlayer 时使用 fd:// 协议
      videoFilePath = targetPath;
      console.log('Index: Video file copied from rawfile to:', videoFilePath);
    } catch (error) {
      console.error('Index: Failed to load video from rawfile:', error);
      // 如果加载失败，videoFilePath 为空，将使用网络 URL
      console.log('Index: Will use fallback network URL if needed');
    }
    
    this.videoCallback = new VideoSurfaceCallback(videoFilePath);
    
    // 使用 vrlib 提供的占位 Context，避免与 ArkUI Context 发生结构类型冲突
    // 使用 asVideo 而不是 asBitmap，连接到视频播放器
    this.vrLibrary = MDVRLibrary.with(new Context())
      .displayMode(MDVRLibrary.DISPLAY_MODE_NORMAL)
      .interactiveMode(MDVRLibrary.INTERACTIVE_MODE_MOTION)
      .asVideo(this.videoCallback)
      .build(this.xComponentController);
      
    this.vrLibrary.onSurfaceReady(surfaceId);
    
    // 从 C++ 侧获取 NativeImage 的 surfaceId
    // 注意：需要等待 C++ 侧 NativeImage 创建完成（通常在 Init() 和 RunGL() 之后）
    // 使用轮询方式获取，直到 surfaceId 有效
    const maxRetries = 30; // 增加到 30 次，因为 C++ 侧可能需要更长时间初始化
    let retryCount = 0;
    
    console.log('Index: Starting to get video surfaceId, maxRetries:', maxRetries);
    
    const tryConnectVideo = async () => {
      if (this.videoCallback === null || this.vrLibrary === null) {
        console.error('Index: videoCallback or vrLibrary is null!');
        return;
      }
      
      // 从 NAPI 获取 NativeImage 的 surfaceId
      const videoSurfaceId = this.vrLibrary.getVideoSurfaceId();
      console.log(`Index: Attempt ${retryCount + 1}/${maxRetries}: Got videoSurfaceId from NAPI:`, videoSurfaceId, 'type:', typeof videoSurfaceId);
      
      // 验证 surfaceId 是否有效（不能为 null、空字符串或 "0"）
      if (videoSurfaceId !== null && videoSurfaceId !== '' && videoSurfaceId !== '0') {
        console.log('Index: ✓ Got valid video surfaceId from NAPI:', videoSurfaceId);
        console.log('Index: Calling setSurfaceIdAndCreatePlayer with surfaceId:', videoSurfaceId);
        try {
          await this.videoCallback.setSurfaceIdAndCreatePlayer(videoSurfaceId);
          console.log('Index: setSurfaceIdAndCreatePlayer completed');
        } catch (error) {
          console.error('Index: Error in setSurfaceIdAndCreatePlayer:', error);
        }
      } else {
        retryCount++;
        if (retryCount < maxRetries) {
          console.log(`Index: Video surfaceId not available yet (retry ${retryCount}/${maxRetries}), got:`, videoSurfaceId, 'will retry in 500ms');
          // 每 500ms 重试一次
          setTimeout(tryConnectVideo, 500);
        } else {
          console.error('Index: ✗ Failed to get valid video surfaceId after', maxRetries, 'retries. Last value:', videoSurfaceId);
          console.error('Index: This means NativeImage was not created properly in C++ side');
        }
      }
    };
    
    // 延迟 1000ms 后开始尝试连接（给 C++ 侧更多时间初始化）
    console.log('Index: Will start trying to get surfaceId in 1000ms...');
    setTimeout(tryConnectVideo, 1000);
  }
}