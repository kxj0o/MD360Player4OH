# md360player

#### 介绍
{**以下是 Gitee 平台说明，您可以替换此简介**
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
