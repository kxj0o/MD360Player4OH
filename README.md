# md360player

#### 介绍

MD360Player 是一个轻量级的开源库，主要用于在移动平台上渲染 360 度全景视频，提供沉浸式的 VR 体验。核心功能主要有：360 度全景视频渲染：将普通视频转换为全景视图，支持通过移动设备（如手机、平板）观看全景内容、兼容 VR 设备，增强沉浸感、支持触摸控制、陀螺仪控制，用户可自由切换视角等}

#### 源码下载
  ```
  git clone https://gitee.com/openharmony-tpc-incubate/md360player.git
  ```


#### 安装教程

1.  下载源码后，使用DevEco Studio打开项目
2.  在菜单栏中找到Build ->Build Hap(s)/App(s) -> Build Hap(s) 编译生成hap包
3.  在默认目录：MD360Player\entry\build\default\outputs\default下找到生成的hap包，默认名为：entry-default-signed.hap

#### 使用说明

1.  打开cmd窗口，执行命令：hdc install MD360Player\entry\build\default\outputs\default\entry-default-signed.hap 安装该包
2.  安装完成后直接启动该应用即可
3.  启动应用后，在URL中输入视频链接地址后，选择播放视频
4.  通过顶部按钮：播放控制、高级控制，选择普通模式/VR模式验证功能即可

#### 流程

1.  页面启动 & 获取视频路径

从路由参数获取视频 URL；若未提供，则使用内置资源 test360video.mp4。
  ```
const params = router.getParams();
if (params['videoUrl']) {
    this.videoUrl = params['videoUrl'];
} else if (params['useLocalFile']) {
    this.videoUrl = ''; // 标记用本地文件
}
  ```
2.  XComponent 加载，触发初始化

XComponent 加载后，调用 initVR(surfaceId)。
  ```
XComponent({ ... })
  .onLoad(async () => {
    const surfaceId = this.xComponentController.getXComponentSurfaceId();
    await this.initVR(surfaceId);
  })
  ```
3.  准备视频文件（如为本地）

若 videoUrl 为空，从 rawfile/test360video.mp4 复制到沙箱。
  ```
const rawFile = await resourceManager.getRawFileContent('test360video.mp4');
fs.writeSync(writeFile.fd, rawFile.buffer);
videoFilePath = `${filesDir}/test360video.mp4`;
  ```
4.  创建回调对象 & 初始化 VR 库

创建 VideoSurfaceCallback 和 MDVRLibrary，绑定上下文与交互模式。
  ```
this.videoCallback = new VideoSurfaceCallback(videoFilePath);
this.vrContext = new Context();
this.vrLibrary = MDVRLibrary.with(this.vrContext)
  .displayMode(MDVRLibrary.DISPLAY_MODE_NORMAL)
  .interactiveMode(MDVRLibrary.INTERACTIVE_MODE_TOUCH)
  .asVideo(this.videoCallback)
  .build(this.xComponentController);
this.vrLibrary.onSurfaceReady(surfaceId);
  ```
5.  轮询获取 C++ 侧的 Video Surface ID

C++ 渲染层会创建一个 NativeImage，其 Surface ID 需通过 getVideoSurfaceId() 获取。
  ```
const videoSurfaceId = this.vrLibrary.getVideoSurfaceId();
if (videoSurfaceId !== null && videoSurfaceId !== '0') {
    await this.videoCallback.setSurfaceIdAndCreatePlayer(videoSurfaceId);
}
  ```
6.  创建 AVPlayer 并绑定 Surface

在 setSurfaceIdAndCreatePlayer 中创建 AVPlayer，并在 initialized 状态设置 surfaceId。
  ```
this.avPlayer = await media.createAVPlayer();
this.avPlayer.on('stateChange', (state) => {
  if (state === 'initialized') {
    this.avPlayer.surfaceId = this.surfaceId;
    this.avPlayer.prepare();
  }
});
this.avPlayer.url = videoUrl;
  ```
7.  播放状态同步

通过 PlaybackStateCallbackImpl 将 AVPlayer 状态同步到 UI（播放/暂停、进度、时长）。
  ```
class PlaybackStateCallbackImpl implements IPlaybackStateCallback {
    onStateChanged(isPlaying) { this.page.isPlaying = isPlaying; }
    onProgressChanged(current, duration) { this.page.currentTime = current; }
}
this.videoCallback.setStateCallback(new PlaybackStateCallbackImpl(this));
  ```
8.  用户交互控制（视角、模式等）

所有控制按钮调用 vrLibrary 的 API。

重置视角：
  ```
this.vrLibrary.resetTouch();
  ```
切换显示模式（普通 / VR）：
  ```
this.vrLibrary.switchDisplayMode(this.vrContext, mode);
const napi = this.vrLibrary.getNapi();
napi.setVRModeEnabled(mode === MDVRLibrary.DISPLAY_MODE_GLASS);
  ```
切换交互模式（触摸 / 陀螺仪）：
  ```
this.vrLibrary.switchInteractiveMode(this.vrContext, mode);
this.updateGyroStateByInteractiveMode(mode);
  ```
小星球视角：
  ```
const cam = this.vrLibrary.updateCamera();
cam.setPitch(90); cam.setYaw(90); cam.setNearScale(-0.5);
  ```
9.  OpenGL 功能控制（Viewport / Scissor / Blend）

通过 MD360Player（NAPI）直接调用 OpenGL 设置。
  ```
const napi = this.vrLibrary.getNapi();

// Viewport
napi.setViewport(x, y, w, h);

// Scissor
napi.setScissor(0, 0, halfW, h);
napi.setScissorEnabled(true);

// Blend
napi.setBlendFunc(0x0302, 0x0303); // SRC_ALPHA, ONE_MINUS_SRC_ALPHA
napi.setBlendEnabled(true);
  ```
10.   页面销毁，释放资源

退出时释放 AVPlayer 和 C++ 渲染资源。

  ```
XComponent().onDestroy(() => {
  this.videoCallback?.release();   // avPlayer.release()
  this.vrLibrary?.onDestroy();     // C++ cleanup
})
  ```
#### 最终端到端流程
  ```
[路由传参]

    → [XComponent onLoad → initVR]

        → [准备视频路径（本地 or 网络）]

            → [创建 VideoSurfaceCallback + MDVRLibrary]

                → [轮询 getVideoSurfaceId()]

                    → [createAVPlayer + 绑定 surfaceId（initialized 状态）]

                        → [prepare → play → 渲染 360° 视频]

                            → [用户操作：播放控制 / 视角 / 模式 / OpenGL]

                                → [页面退出 → release AVPlayer + onDestroy VR]
  ```
### 接口说明

| 接口                                                                                              | 输入                                                                 | 输出                  | 说明与使用位置                                                                |
|-------------------------------------------------------------------------------------------------|--------------------------------------------------------------------|---------------------|------------------------------------------------------------------------|
| MDVRLibrary.with(context).displayMode().interactiveMode().asVideo(callback).build(controller)   | Context、显示/交互模式、IOnSurfaceReadyCallback、XComponentController       | boolean             | 初始化 VR 播放实例，在initVR中创建vrLibrary。                                       |
| vrLibrary.onSurfaceReady(surfaceId)                                                             | string surfaceId                                                   | void                | 将 XComponent 的 surface 传给 VR 底层，在initVR。                               |
| vrLibrary.onDestroy()                                                                           | 无                                                                  | void                | 页面销毁时释放资源，XComponent.onDestroy中调用。                                     |
| vrLibrary.onDrag(distanceX, distanceY)                                                          | number,number                                                      | void                | 触摸拖拽时更新视角，在PanGestureonActionUpdate中。                                  |
| vrLibrary.getVideoSurfaceId()                                                                   | 无                                                                  | string              | 从 NAPI取视频渲染surfaceId，在initVR的重试逻辑中。                                    |
| vrLibrary.setEyePickChangedListener({onHotspotHit})                                             | 监听对象                                                               | void                | 热点命中回调，在setupInfoListeners。                                            |
| vrLibrary.resetTouch()                                                                          | 无                                                                  | void                | 重置视角，在resetView/setViewDirection/setNormalView。                        |
| vrLibrary.updateCamera()                                                                        | 无                                                                  | MDDirectorCamUpdate | 获取相机更新器，在视角设置函数中。                                                      |
| vrLibrary.resetEyePick()                                                                        | 无                                                                  | void                | 清除热点选中状态，setupInfoListeners的定时清理内。                                     |
| vrLibrary.switchDisplayMode(context, mode)                                                      | Context,number mode                                                | void                | 切换普通/VR显示模式，在switchDisplayMode。                                        |
| vrLibrary.switchInteractiveMode(context, mode)                                                  | Context,number mode                                                | void                | 切换交互模式，在switchInteractiveMode。                                         |
| vrLibrary.switchProjectionMode(context, mode)                                                   | Context,number mode                                                | void                | 切换投影模式，在switchProjectionMode。                                          |
| vrLibrary.setAntiDistortionEnabled(enabled)                                                     | boolean                                                            | void                | 切换抗畸变，在toggleAntiDistortion。                                           |
| vrLibrary.getNapi()                                                                             | 无                                                                  | MD360Player         | 取得原生 NAPI句柄，在多处调用getNapi()。                                            |
| vrLibrary.getDirectorBrief()                                                                    | 无                                                                  | string              | 获取视角信息，在热点回调中显示。                                                       |
| clear()                                                                                         | 无                                                                  | void                | 清空上次相机增量，在视角调整前调用。                                                     |
| setPitch(p)/setYaw(y)/setRoll(r)                                                                | number                                                             | void                | 设置俯仰/偏航/滚转，在setViewDirection、setLittlePlanetView。                      |
| setNearScale(value)                                                                             | number                                                             | void                | 调整近裁剪比例，在setLittlePlanetView。                                          |
| setEyeZ(value)                                                                                  | number                                                             | void                | 调整相机Z 位置，在setLittlePlanetView。                                         |
| isChanged()                                                                                     | 无                                                                  | boolean             | 检查更新是否生效，调试日志中使用。                                                      |
| onSurfaceReady(surface)                                                                         | Object surface                                                     | void                | VideoSurfaceCallback实现，供asVideo(...)传入，Surface就绪时回调。                   |
| new Context()                                                                                   | 无                                                                  | Context             | 在initVR中创建并传入MDVRLibrary.with(...)。                                    |
| setViewport(x, y, w, h)                                                                         | number, number, number, number                                     | void                | 视口设置：initViewport、toggleViewport、resetViewport、resetAllOpenGLSettings。 |
| setScissor(x, y, w, h)/setScissorEnabled(enabled)                                               | number.../boolean                                                  | void                | 裁剪设置：setScissorLeftHalf、toggleScissor、resetAllOpenGLSettings。          |
| setBlendEnabled(enabled)                                                                        | boolean                                                            | void                | 开关混合：toggleBlend、resetAllOpenGLSettings、setStandardBlend。              |
| setBlendFunc(src, dst)                                                                          | number, number                                                     | void                | 设置混合参数：setStandardBlend。                                               |
| setVRModeEnabled(enabled)                                                                       | boolean                                                            | number              | 切换VR 模式：switchDisplayMode中调用。                                          |
| setIPD(ipd)                                                                                     | number                                                             | number              | 设置双眼距离：switchDisplayMode中调用。                                           |
| setBarrelDistortionEnabled(enabled)                                                             | boolean                                                            | number              | 开关桶形畸变：switchDisplayMode中调用。                                           |
| setBarrelDistortionParams(k1, k2, scale)                                                        | number, number, number                                             | number              | 设置畸变参数：switchDisplayMode中调用。                                           |
| setProjectionMode(mode)                                                                         | number                                                             | void                | 同步投影模式：switchProjectionMode中调用。                                        |
| turnOnGyro()/turnOffGyro()                                                                      | 无                                                                  | void                | 启停陀螺仪：updateGyroStateByInteractiveMode。                                |
| turnOnInGL()/turnOffInGL()                                                                      | 无                                                                  | void                | GL 侧启停：updateGyroStateByInteractiveMode。                               |
| onResume()/onPause()                                                                            | 无                                                                  | void                | 生命周期同步：updateGyroStateByInteractiveMode。                               |
| isSupport()                                                                                     | 无                                                                  | boolean             | 检测设备陀螺仪支持：switchInteractiveMode。                                       |
| updateGyroData(quatX, quatY, quatZ, quatW)                                                      | 四元数                                                                | void                | 把传感器四元数喂给 C++：startGyroSensor回调中。                                      |