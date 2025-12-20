# Android 项目功能实现对比

## 概述
本文档对比了 HarmonyOS 项目中标记为"未实现"或"未来可能需要"的功能，在 Android 项目中的实际实现情况。

---

## 一、位图纹理（MD360BitmapTexture）

### ✅ **Android 项目中已实现**

**实现位置：** `vrlib/src/main/java/com/asha/vrlib/texture/MD360BitmapTexture.java`

**关键实现：**
```java
// 1. 生成纹理
GLES20.glGenTextures(1, textureHandle, 0);

// 2. 绑定纹理
GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, textureId);

// 3. 设置纹理参数
GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_NEAREST);
GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_NEAREST);
GLES20.glTexParameterf(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE);
GLES20.glTexParameterf(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE);

// 4. 上传位图数据
GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0);

// 5. 查询最大纹理尺寸
GLES20.glGetIntegerv(GLES20.GL_MAX_TEXTURE_SIZE, maxSize, 0);
```

**功能特点：**
- ✅ 支持异步加载位图（通过 `IBitmapProvider` 接口）
- ✅ 自动处理纹理尺寸限制（查询 `GL_MAX_TEXTURE_SIZE`）
- ✅ 使用 `SoftReference` 管理位图内存
- ✅ 支持纹理更新（`notifyChanged()` 触发重新加载）

**使用场景：**
- 360 度全景图片播放
- 热点图标渲染
- 自定义纹理

---

## 二、立方体贴图（MD360CubemapTexture）

### ✅ **Android 项目中已实现**

**实现位置：** `vrlib/src/main/java/com/asha/vrlib/texture/MD360CubemapTexture.java`

**关键实现：**
```java
// 1. 生成立方体贴图纹理
GLES20.glGenTextures(1, textureHandle, 0);

// 2. 绑定立方体贴图
GLES20.glBindTexture(GLES20.GL_TEXTURE_CUBE_MAP, textureId);

// 3. 设置纹理参数
GLES20.glTexParameteri(GLES20.GL_TEXTURE_CUBE_MAP, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR);
GLES20.glTexParameteri(GLES20.GL_TEXTURE_CUBE_MAP, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR);
GLES20.glTexParameteri(GLES20.GL_TEXTURE_CUBE_MAP, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE);
GLES20.glTexParameteri(GLES20.GL_TEXTURE_CUBE_MAP, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE);

// 4. 上传每个面的位图（6个面）
GLUtils.texImage2D(CUBE_TARGETS[face], 0, bitmap, 0);

// 5. 设置 shader 中的 isSkybox 标志
GLES20.glUniform1iv(program.getIsSkyboxHandle(), 1, sIsSkybox, 0);
```

**立方体贴图面定义：**
```java
public static final int CUBE_FRONT = 0;   // GL_TEXTURE_CUBE_MAP_NEGATIVE_Z
public static final int CUBE_BACK = 1;    // GL_TEXTURE_CUBE_MAP_POSITIVE_Z
public static final int CUBE_LEFT = 2;    // GL_TEXTURE_CUBE_MAP_NEGATIVE_X
public static final int CUBE_RIGHT = 3;  // GL_TEXTURE_CUBE_MAP_POSITIVE_X
public static final int CUBE_TOP = 4;     // GL_TEXTURE_CUBE_MAP_POSITIVE_Y
public static final int CUBE_BOTTOM = 5; // GL_TEXTURE_CUBE_MAP_NEGATIVE_Y
```

**功能特点：**
- ✅ 支持 6 个面的立方体贴图
- ✅ 异步加载每个面的位图
- ✅ 使用特殊的 shader（`isSkybox` 标志）
- ✅ 支持立方体贴图格式的 360 度全景

**使用场景：**
- 立方体贴图格式的 360 度全景
- 天空盒渲染

---

## 三、视口/裁剪（glViewport/glScissor）

### ✅ **Android 项目中已实现**

**实现位置：**
1. `MD360Renderer.java:113-115, 125` - 分屏渲染
2. `MDBarrelDistortionLinePipe.java:90-94` - 桶形畸变分屏
3. `MDMultiFishEyePlugin.java:122-124, 139` - 多鱼眼分屏

**关键实现：**
```java
// 分屏渲染示例（MD360Renderer.java）
int width = (int) (this.mWidth * 1.0f / size);
int height = mHeight;

for (int i = 0; i < size; i++){
    // 设置视口（每个屏幕的位置和大小）
    GLES20.glViewport(width * i, 0, width, height);
    
    // 启用裁剪测试
    GLES20.glEnable(GLES20.GL_SCISSOR_TEST);
    GLES20.glScissor(width * i, 0, width, height);
    
    // 渲染内容
    mainPlugin.renderer(i, width, height, director);
    
    // 禁用裁剪测试
    GLES20.glDisable(GLES20.GL_SCISSOR_TEST);
}
```

**功能特点：**
- ✅ 支持多屏/分屏渲染（用于 VR 眼镜的双屏显示）
- ✅ 每个屏幕独立设置视口和裁剪区域
- ✅ 用于桶形畸变和多鱼眼效果的分屏渲染

**使用场景：**
- VR 眼镜双屏显示（`DISPLAY_MODE_GLASS`）
- 桶形畸变效果的分屏渲染
- 多鱼眼效果的分屏渲染

---

## 四、帧缓冲区（FBO - Frame Buffer Object）

### ✅ **Android 项目中已实现**

**实现位置：** `vrlib/src/main/java/com/asha/vrlib/plugins/MDDrawingCache.java`

**关键实现：**
```java
// 1. 创建帧缓冲区
int[] frameBuffer = new int[1];
GLES20.glGenFramebuffers(1, frameBuffer, 0);
GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, frameBuffer[0]);

// 2. 创建渲染缓冲区（深度缓冲）
int[] renderbufferIds = { 0 };
GLES20.glGenRenderbuffers(1, renderbufferIds, 0);
GLES20.glBindRenderbuffer(GLES20.GL_RENDERBUFFER, renderbufferIds[0]);
GLES20.glRenderbufferStorage(GLES20.GL_RENDERBUFFER, GLES20.GL_DEPTH_COMPONENT16, width, height);

// 3. 创建纹理（颜色缓冲）
int[] textureIds = { 0 };
GLES20.glGenTextures(1, textureIds, 0);
GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, textureIds[0]);
GLES20.glTexImage2D(GLES20.GL_TEXTURE_2D, 0, GLES20.GL_RGBA, width, height, 0, GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, null);

// 4. 附加到帧缓冲区
GLES20.glFramebufferTexture2D(GLES20.GL_FRAMEBUFFER, GLES20.GL_COLOR_ATTACHMENT0, GLES20.GL_TEXTURE_2D, mTextureIdOutput, 0);
GLES20.glFramebufferRenderbuffer(GLES20.GL_FRAMEBUFFER, GLES20.GL_DEPTH_ATTACHMENT, GLES20.GL_RENDERBUFFER, renderbufferIds[0]);

// 5. 检查帧缓冲区完整性
int status = GLES20.glCheckFramebufferStatus(GLES20.GL_FRAMEBUFFER);
if (status != GLES20.GL_FRAMEBUFFER_COMPLETE) {
    throw new RuntimeException("Framebuffer is not complete");
}

// 6. 绑定/解绑帧缓冲区
public void bind(int totalWidth, int totalHeight) {
    GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, originalFramebufferId, 0);
    GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, this.mFrameBufferId);
}

public void unbind() {
    GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, this.originalFramebufferId[0]);
}
```

**功能特点：**
- ✅ 完整的帧缓冲区管理（创建、绑定、解绑、删除）
- ✅ 支持颜色缓冲和深度缓冲
- ✅ 用于离屏渲染（后处理效果）

**使用场景：**
- 桶形畸变效果（`MDBarrelDistortionLinePipe`）
- 多鱼眼效果（`MDMultiFishEyePlugin`）
- 后处理渲染管线

---

## 五、混合模式（glBlend）

### ✅ **Android 项目中已实现**

**实现位置：** `vrlib/src/main/java/com/asha/vrlib/plugins/hotspot/MDAbsHotspot.java:112-117`

**关键实现：**
```java
// 启用混合模式（用于透明渲染）
GLES20.glEnable(GLES20.GL_BLEND);
GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA, GLES20.GL_ONE_MINUS_SRC_ALPHA);

// 绘制透明对象
object3D.draw();

// 禁用混合模式
GLES20.glDisable(GLES20.GL_BLEND);
```

**功能特点：**
- ✅ 支持 Alpha 混合（透明渲染）
- ✅ 使用标准的 Alpha 混合函数
- ✅ 用于热点（Hotspot）的透明渲染

**使用场景：**
- 热点图标渲染（带透明度）
- 自定义 UI 元素的透明渲染

---

## 六、渲染状态控制

### ✅ **Android 项目中已实现**

**实现位置：** `vrlib/src/main/java/com/asha/vrlib/MD360Renderer.java:62-65`

**关键实现：**
```java
// 启用面剔除
GLES20.glEnable(GLES20.GL_CULL_FACE);

// 深度测试（注释掉，但代码存在）
// GLES20.glEnable(GLES20.GL_DEPTH_TEST);
```

**功能特点：**
- ✅ 支持面剔除（`GL_CULL_FACE`）
- ✅ 支持深度测试（`GL_DEPTH_TEST`，虽然默认注释）
- ✅ 通过 NAPI 接口可以控制（`setCullFaceEnabled`, `setDepthTestEnabled`）

---

## 七、查询最大纹理尺寸

### ✅ **Android 项目中已实现**

**实现位置：**
- `MD360BitmapTexture.java:86`
- `MD360CubemapTexture.java:136`

**关键实现：**
```java
int[] maxSize = new int[1];
GLES20.glGetIntegerv(GLES20.GL_MAX_TEXTURE_SIZE, maxSize, 0);
// maxSize[0] 包含最大纹理尺寸（通常是 4096 或更大）
```

**功能特点：**
- ✅ 动态查询 GPU 支持的最大纹理尺寸
- ✅ 用于限制位图加载尺寸，避免超出 GPU 限制

---

## 总结对比表

| 功能 | HarmonyOS 项目状态 | Android 项目状态 | 实现优先级 |
|------|-------------------|-----------------|-----------|
| **位图纹理** | ❌ 未实现 | ✅ 已实现 | ⚠️ 中等（如果支持静态图片） |
| **立方体贴图** | ❌ 未实现 | ✅ 已实现 | ⚠️ 中等（如果支持立方体格式） |
| **视口/裁剪** | ❌ 未实现 | ✅ 已实现 | ⚠️ 低（如果支持 VR 眼镜） |
| **帧缓冲区** | ❌ 未实现 | ✅ 已实现 | ⚠️ 低（如果支持后处理效果） |
| **混合模式** | ❌ 未实现 | ✅ 已实现 | ⚠️ 低（如果支持热点渲染） |
| **渲染状态控制** | ✅ 部分实现 | ✅ 已实现 | ✅ 已完成 |
| **查询最大纹理尺寸** | ❌ 未实现 | ✅ 已实现 | ⚠️ 低（使用占位值即可） |

---

## 建议

### 当前阶段（视频播放）
- ✅ **保持现状**：只实现视频纹理，其他功能暂不实现
- ✅ **核心功能已实现**：视频播放、360 度渲染、交互控制

### 未来扩展（如果需要）
1. **位图纹理**：如果支持静态 360 度图片，可以参考 Android 实现
2. **立方体贴图**：如果支持立方体格式，可以参考 Android 实现
3. **视口/裁剪**：如果支持 VR 眼镜，需要实现分屏渲染
4. **帧缓冲区**：如果支持后处理效果（桶形畸变、多鱼眼），需要实现
5. **混合模式**：如果支持热点渲染，需要实现

### 实现参考
所有功能都可以参考 Android 项目的实现：
- **位图纹理**：`MD360BitmapTexture.java`
- **立方体贴图**：`MD360CubemapTexture.java`
- **视口/裁剪**：`MD360Renderer.java`, `MDBarrelDistortionLinePipe.java`
- **帧缓冲区**：`MDDrawingCache.java`
- **混合模式**：`MDAbsHotspot.java`

