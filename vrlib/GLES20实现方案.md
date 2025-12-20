# ETS 侧 GLES20 调用实现方案

## 总体策略

**核心原则：**
- ✅ **C++ 侧已实现的**：保持注释，不需要恢复
- ✅ **通过 NAPI 接口实现的**：使用现有或新增的 C++ 接口
- ⚠️ **未来可能需要**：标记为 TODO，根据需求决定是否实现

---

## 一、矩阵上传类（✅ 已通过 C++ 实现）

### 1. `MD360Director.ets:89-91` - MVP 矩阵上传

**被注释的代码：**
```typescript
// GLES20.glUniformMatrix4fv(program.getMVMatrixHandle(), 1, false, this.mMVMatrix, 0);
// GLES20.glUniformMatrix4fv(program.getMVPMatrixHandle(), 1, false, this.mMVPMatrix, 0);
```

**实现方案：** ✅ **保持注释，不需要恢复**

**原因：**
- C++ 侧在 `md_renderer.cc:76` 中已经调用 `glUniformMatrix4fv(u_mvp_matrix_loc_, 1, GL_FALSE, mvp)`
- ETS 侧通过 `mNapi.updateMVPMatrix(mvpMatrix)` 传递矩阵给 C++ 侧
- 当前架构下，ETS 只负责计算矩阵，C++ 负责上传到 GPU

**当前实现：**
```typescript
// MD360Renderer.ets:143-150
if (this.mNapi && i == 0 && this.mSurfaceReady) {
  const mvpMatrix = director.getMVPMatrix();
  if (mvpMatrix != null && mvpMatrix.length >= 16 && MD360Renderer.isMatrixValid(mvpMatrix)) {
    this.mNapi.updateMVPMatrix(mvpMatrix);  // ✅ 已实现
  }
}
```

---

## 二、着色器程序类（✅ 已在 C++ 侧实现）

### 2. `MD360Program.ets` - 着色器编译、链接、使用

**被注释的代码：**
```typescript
// const vertexShaderHandle = GLUtil.compileShader(GLES20.GL_VERTEX_SHADER, vertexShader);
// const fragmentShaderHandle = GLUtil.compileShader(GLES20.GL_FRAGMENT_SHADER, fragmentShader);
// this.mProgramHandle = GLUtil.createAndLinkProgram(...);
// this.mMVPMatrixHandle = GLES20.glGetUniformLocation(this.mProgramHandle, "u_MVPMatrix");
// GLES20.glUseProgram(this.mProgramHandle);
```

**实现方案：** ✅ **保持注释，不需要恢复**

**原因：**
- C++ 侧在 `md_renderer.cc:145-174` 的 `InitShaders()` 中已完成：
  - 编译顶点和片段着色器
  - 链接着色器程序
  - 获取所有 uniform 位置（`u_mvp_matrix_loc_`, `u_texture_loc_`, `u_st_matrix_loc_`）
  - 在 `OnDrawFrame()` 中调用 `glUseProgram(program_)`

**当前实现：**
- C++ 侧：`md_renderer.cc:145-174` (InitShaders)
- C++ 侧：`md_renderer.cc:64` (glUseProgram)

---

## 三、纹理操作类（部分需要实现）

### 3. `MD360VideoTexture.ets` - 视频纹理（✅ 已通过 NativeImage 实现）

**被注释的代码：**
```typescript
// GLES20.glGenTextures(1, textures, 0);
// GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, textures[0]);
// GLES20.glTexParameterf(...);
```

**实现方案：** ✅ **保持注释，不需要恢复**

**原因：**
- C++ 侧通过 `MDNativeImageRef` 和 `OH_NativeImage` 管理视频纹理
- 纹理 ID 在 C++ 侧生成：`md_renderer.cc:194` (`glGenTextures(1, &texture_id_)`)
- 纹理绑定在 C++ 侧完成：`md_renderer.cc:66-68`

**当前实现：**
- C++ 侧：`md_renderer.cc:194` (glGenTextures)
- C++ 侧：`md_renderer.cc:66-68` (glActiveTexture, glBindTexture)

---

### 4. `MD360BitmapTexture.ets` - 位图纹理（⚠️ 未来可能需要）

**被注释的代码：**
```typescript
// GLES20.glGenTextures(1, textureHandle, 0);
// GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, textureId);
// GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, ...);
// GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0);
// GLES20.glUniform1i(program.getTextureUniformHandle(), 0);
```

**实现方案：** ⚠️ **如果未来需要支持位图纹理，需要在 C++ 侧添加接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual int UploadTexture2D(int textureId, uint8_t* data, int width, int height, int format) = 0;
virtual int CreateTexture2D(int* outTextureId) = 0;
virtual int SetTextureParameter(int textureId, int param, int value) = 0;
```

**当前状态：** 
- ❌ 未实现（当前 C++ 侧只支持视频纹理）
- 如果不需要位图纹理功能，可以保持注释

---

### 5. `MD360CubemapTexture.ets` - 立方体贴图（⚠️ 未来可能需要）

**被注释的代码：**
```typescript
// GLES20.glBindTexture(GLES20.GL_TEXTURE_CUBE_MAP, textureId);
// GLES20.glTexParameteri(GLES20.GL_TEXTURE_CUBE_MAP, ...);
// GLUtils.texImage2D(MD360CubemapTexture.CUBE_TARGETS[face], 0, bitmap, 0);
```

**实现方案：** ⚠️ **如果未来需要支持立方体贴图，需要在 C++ 侧添加接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual int UploadCubemapFace(int textureId, int face, uint8_t* data, int width, int height) = 0;
virtual int CreateCubemapTexture(int* outTextureId) = 0;
```

**当前状态：** 
- ❌ 未实现
- 如果不需要立方体贴图功能，可以保持注释

---

## 四、渲染状态控制类（部分需要实现）

### 6. `MD360Renderer.ets:65-70` - 初始化渲染状态

**被注释的代码：**
```typescript
// GLES20.glClearColor(0.0, 0.0, 0.0, 0.0);
// GLES20.glEnable(GLES20.GL_CULL_FACE);
// GLES20.glEnable(GLES20.GL_DEPTH_TEST);
```

**实现方案：** ✅ **部分已在 C++ 侧实现，部分可添加接口**

**当前状态：**
- ✅ `glClearColor` 已在 C++ 侧实现：`md_renderer.cc:59`
- ⚠️ `glEnable(GL_CULL_FACE)` 和 `glEnable(GL_DEPTH_TEST)` 未实现

**建议：**
- 如果需要在 ETS 侧控制，可添加 C++ 接口：
```cpp
virtual void SetRenderState(int state, bool enabled) = 0;
// 调用示例：SetRenderState(GL_CULL_FACE, true);
```

- 或者直接在 C++ 侧初始化时启用（推荐）：
```cpp
// 在 md_renderer.cc 的 InitShaders() 或 RunGL() 中添加
glEnable(GL_CULL_FACE);
glEnable(GL_DEPTH_TEST);
```

---

### 7. `MD360Renderer.ets:96-97` - 清除缓冲区

**被注释的代码：**
```typescript
// GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT | GLES20.GL_DEPTH_BUFFER_BIT);
```

**实现方案：** ✅ **已在 C++ 侧实现**

**当前实现：**
- C++ 侧：`md_renderer.cc:59-60`
```cpp
glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
```

**结论：** ✅ **保持注释，不需要恢复**

---

### 8. `MD360Renderer.ets:128-130, 153` - 视口和裁剪

**被注释的代码：**
```typescript
// GLES20.glViewport(width * i, 0, width, height);
// GLES20.glEnable(GLES20.GL_SCISSOR_TEST);
// GLES20.glScissor(width * i, 0, width, height);
// GLES20.glDisable(GLES20.GL_SCISSOR_TEST);
```

**实现方案：** ⚠️ **如果支持多屏/分屏渲染，需要添加 C++ 接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual void SetViewport(int x, int y, int width, int height) = 0;
virtual void SetScissor(int x, int y, int width, int height) = 0;
virtual void EnableScissorTest(bool enabled) = 0;
```

**当前状态：**
- ❌ 未实现（当前 C++ 侧只支持单屏渲染）
- 如果不需要分屏功能，可以保持注释

**实现优先级：** 低（当前架构只支持单屏）

---

### 9. `MDBarrelDistortionLinePipe.ets:79, 93-95, 97` - 桶形畸变渲染

**被注释的代码：**
```typescript
// GLES20.glClear(...);
// GLES20.glViewport(...);
// GLES20.glEnable(GLES20.GL_SCISSOR_TEST);
// GLES20.glScissor(...);
```

**实现方案：** ⚠️ **桶形畸变是后处理效果，当前 C++ 侧未实现**

**当前状态：**
- ❌ 未实现（需要帧缓冲区和后处理管线）
- 这是高级功能，如果不需要可以保持注释

**如果未来需要实现：**
- 需要在 C++ 侧添加帧缓冲区管理
- 需要实现后处理渲染管线

---

## 五、顶点缓冲区类（✅ 已在 C++ 侧实现）

### 10. `MDAbsObject3D.ets:44-45, 60-61` - 上传顶点数据

**被注释的代码：**
```typescript
// GLES20.glVertexAttribPointer(positionHandle, MDAbsObject3D.sPositionDataSize, GLES20.GL_FLOAT, false, 0, vertexBuffer);
// GLES20.glEnableVertexAttribArray(positionHandle);
```

**实现方案：** ✅ **保持注释，不需要恢复**

**原因：**
- C++ 侧在 `md_object_3d.cc:99-107` 中使用 VBO 管理顶点数据
- 在 `Draw()` 方法中调用 `glEnableVertexAttribArray` 和 `glVertexAttribPointer`

**当前实现：**
- C++ 侧：`md_object_3d.cc:99-107` (UploadData)
- C++ 侧：`md_object_3d.cc:101-107` (Draw)

---

## 六、绘制调用类（✅ 已在 C++ 侧实现）

### 11. `MDAbsObject3D.ets:109-111` - 绘制 3D 对象

**被注释的代码：**
```typescript
// GLES20.glDrawElements(GLES20.GL_TRIANGLES, this.getNumIndices(), GLES20.GL_UNSIGNED_SHORT, this.getIndicesBuffer());
// GLES20.glDrawArrays(GLES20.GL_TRIANGLES, 0, this.getNumIndices());
```

**实现方案：** ✅ **保持注释，不需要恢复**

**原因：**
- C++ 侧在 `md_object_3d.cc:110` 中调用 `glDrawElements`

**当前实现：**
- C++ 侧：`md_object_3d.cc:110`

---

## 七、帧缓冲区类（⚠️ 未来可能需要）

### 12. `MDDrawingCache.ets` - 离屏渲染

**被注释的代码：**
```typescript
// GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, this.mFrameBufferId);
// GLES20.glDeleteFramebuffers(1, [this.mFrameBufferId], 0);
// GLES20.glDeleteRenderbuffers(1, [this.mRenderBufferId], 0);
// GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, ...);
```

**实现方案：** ⚠️ **如果未来需要后处理效果，需要添加 C++ 接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual int CreateFramebuffer(int* outFboId, int* outTextureId, int width, int height) = 0;
virtual void BindFramebuffer(int fboId) = 0;
virtual void UnbindFramebuffer() = 0;
virtual void DeleteFramebuffer(int fboId) = 0;
```

**当前状态：**
- ❌ 未实现（用于多鱼眼、桶形畸变等后处理）
- 如果不需要后处理功能，可以保持注释

---

## 八、混合模式类（⚠️ 未来可能需要）

### 13. `MDAbsHotspot.ets:134-138` - 热点透明渲染

**被注释的代码：**
```typescript
// GLES20.glEnable(GLES20.GL_BLEND);
// GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA, GLES20.GL_ONE_MINUS_SRC_ALPHA);
// GLES20.glDisable(GLES20.GL_BLEND);
```

**实现方案：** ⚠️ **如果未来需要在 C++ 侧渲染热点，需要添加接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual void SetBlendMode(bool enabled, int srcFactor, int dstFactor) = 0;
```

**当前状态：**
- ❌ 未实现（热点渲染功能）
- 如果热点在 ETS 侧渲染（通过其他方式），可以保持注释

---

## 九、查询类（⚠️ 部分需要）

### 14. `MD360BitmapTexture.ets:84` - 查询最大纹理尺寸

**被注释的代码：**
```typescript
// GLES20.glGetIntegerv(GLES20.GL_MAX_TEXTURE_SIZE, maxSize, 0);
```

**实现方案：** ⚠️ **如果需要精确值，可添加 C++ 接口**

**建议的 C++ 接口：**
```cpp
// 在 md_renderer.h 中添加
virtual int GetMaxTextureSize() = 0;
```

**当前状态：**
- ⚠️ 使用占位值 4096
- 如果不需要精确值，可以保持现状

---

## 总结与建议

### ✅ **保持注释，不需要恢复的（已在 C++ 侧实现）：**

1. ✅ MVP 矩阵上传 (`MD360Director.ets:89-91`)
2. ✅ 着色器编译/链接/使用 (`MD360Program.ets`)
3. ✅ 视频纹理操作 (`MD360VideoTexture.ets`)
4. ✅ 清除缓冲区 (`MD360Renderer.ets:96-97`)
5. ✅ 顶点缓冲区上传 (`MDAbsObject3D.ets`)
6. ✅ 绘制调用 (`MDAbsObject3D.ets:109-111`)

### ⚠️ **未来可能需要实现的（根据需求决定）：**

1. ⚠️ 位图纹理上传（如果支持静态图片）
2. ⚠️ 立方体贴图（如果支持全景立方体）
3. ⚠️ 视口/裁剪控制（如果支持多屏/分屏）
4. ⚠️ 帧缓冲区管理（如果支持后处理效果）
5. ⚠️ 混合模式（如果在 C++ 侧渲染热点）
6. ⚠️ 渲染状态控制（如果需要精细控制）

### 📝 **当前建议：**

1. **保持现有架构**：ETS 计算数据 → C++ 渲染
2. **所有被注释的 GLES20 调用保持注释**，不需要恢复
3. **如果未来需要新功能**，再考虑在 C++ 侧添加对应接口
4. **在代码中添加注释说明**，解释为什么保持注释

### 🔧 **可选：添加代码注释说明**

建议在关键位置添加注释，说明为什么保持注释：

```typescript
// 注意：此处的 GLES20 调用已在 C++ 侧实现
// - MVP 矩阵上传：通过 mNapi.updateMVPMatrix() 传递给 C++ 侧
// - 着色器程序：C++ 侧在 InitShaders() 中完成
// - 绘制调用：C++ 侧在 OnDrawFrame() 中完成
// 详见：vrlib/GLES20实现方案.md
```

