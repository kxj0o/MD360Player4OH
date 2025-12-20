# GLES20 调用分析与 C++ 侧方法需求评估

## 一、当前 ETS 侧被注释的 GLES20 调用分类

### 1. **矩阵上传** (glUniformMatrix4fv)
**位置：**
- `MD360Director.ets:89-91` - 上传 MV 矩阵和 MVP 矩阵
- `MD360Renderer.ets` - 其他矩阵上传

**当前状态：**
- ✅ **已在 C++ 侧实现**：通过 `UpdateMVPMatrix(float* matrix)` 接口
- C++ 侧在 `md_renderer.cc:76` 中调用 `glUniformMatrix4fv(u_mvp_matrix_loc_, 1, GL_FALSE, mvp)`

**结论：** ✅ **不需要**额外暴露，已有 `updateMVPMatrix` 接口

---

### 2. **着色器程序管理** (glUseProgram, glGetUniformLocation, glGetAttribLocation)
**位置：**
- `MD360Program.ets:53-60, 75` - 获取 uniform/attribute 位置，使用程序

**当前状态：**
- ✅ **已在 C++ 侧实现**：在 `md_renderer.cc` 的 `InitShaders()` 中完成
- C++ 侧已经编译、链接着色器，并获取所有 uniform 位置
- C++ 侧在 `OnDrawFrame()` 中调用 `glUseProgram(program_)`

**结论：** ✅ **不需要**暴露，C++ 侧已完全封装

---

### 3. **纹理操作** (glGenTextures, glBindTexture, glActiveTexture, glTexParameteri/f)
**位置：**
- `MD360BitmapTexture.ets` - 位图纹理
- `MD360VideoTexture.ets` - 视频纹理（通过 NativeImage）
- `MD360CubemapTexture.ets` - 立方体贴图

**当前状态：**
- ✅ **视频纹理已在 C++ 侧实现**：通过 `MDNativeImageRef` 和 `OH_NativeImage`
- ⚠️ **位图和立方体贴图未实现**：如果未来需要支持，可能需要暴露接口

**结论：** 
- 视频纹理：✅ **不需要**，已通过 NativeImage 实现
- 位图/立方体贴图：⚠️ **未来可能需要**，但当前架构中 C++ 侧只处理视频纹理

---

### 4. **渲染状态控制** (glClear, glClearColor, glEnable/Disable, glViewport, glScissor)
**位置：**
- `MD360Renderer.ets:65-70, 96-97, 128-130, 153` - 清除、视口、裁剪
- `MDBarrelDistortionLinePipe.ets` - 桶形畸变渲染
- `MDMultiFishEyePlugin.ets` - 多鱼眼渲染

**当前状态：**
- ✅ **部分已在 C++ 侧实现**：
  - `glClearColor` 和 `glClear` 在 `md_renderer.cc:59-60`
  - 视口和裁剪在 ETS 侧被注释，但 C++ 侧可以控制
- ⚠️ **多屏/分屏渲染未实现**：ETS 侧有 `glViewport` 和 `glScissor` 用于分屏

**结论：** 
- 基本清除：✅ **不需要**，C++ 侧已实现
- 视口/裁剪：⚠️ **可能需要**，如果未来需要支持多屏/分屏渲染

---

### 5. **顶点缓冲区** (glVertexAttribPointer, glEnableVertexAttribArray)
**位置：**
- `MDAbsObject3D.ets:44-45, 60-61` - 上传顶点和纹理坐标

**当前状态：**
- ✅ **已在 C++ 侧实现**：在 `md_object_3d.cc` 的 `UploadData()` 和 `Draw()` 中
- C++ 侧使用 VBO (Vertex Buffer Object) 管理顶点数据

**结论：** ✅ **不需要**暴露，C++ 侧已完全封装

---

### 6. **绘制调用** (glDrawElements, glDrawArrays)
**位置：**
- `MDAbsObject3D.ets:109-111` - 绘制 3D 对象

**当前状态：**
- ✅ **已在 C++ 侧实现**：在 `md_object_3d.cc:110` 中调用 `glDrawElements`

**结论：** ✅ **不需要**暴露，C++ 侧已实现

---

### 7. **帧缓冲区** (glBindFramebuffer, glDeleteFramebuffers)
**位置：**
- `MDDrawingCache.ets` - 用于多鱼眼/桶形畸变的离屏渲染

**当前状态：**
- ❌ **未在 C++ 侧实现**：这是高级功能，用于后处理效果

**结论：** ⚠️ **未来可能需要**，但当前 C++ 侧架构不包含后处理管线

---

### 8. **混合模式** (glEnable(GL_BLEND), glBlendFunc)
**位置：**
- `MDAbsHotspot.ets:134-138` - 热点透明渲染

**当前状态：**
- ❌ **未在 C++ 侧实现**：热点渲染功能

**结论：** ⚠️ **未来可能需要**，如果要在 C++ 侧渲染热点

---

## 二、当前 C++ 侧已实现的功能

查看 `md_renderer.cc` 和 `md_object_3d.cc`，C++ 侧已经实现了：

1. ✅ **完整的渲染循环** (`RunGL()`)
2. ✅ **着色器编译和链接** (`InitShaders()`)
3. ✅ **MVP 矩阵上传** (`UpdateMVPMatrix()`)
4. ✅ **纹理绑定** (通过 NativeImage)
5. ✅ **顶点缓冲区管理** (VBO)
6. ✅ **绘制调用** (`object3d_->Draw()`)
7. ✅ **清除缓冲区** (`glClear`)

## 三、结论与建议

### ✅ **当前架构下不需要在 C++ 侧暴露更多 OpenGL 方法**

**原因：**
1. **C++ 侧已经实现了完整的渲染管线**，所有核心 OpenGL 调用都在 C++ 侧完成
2. **ETS 侧只需要计算矩阵**，然后通过 `updateMVPMatrix` 传给 C++ 侧
3. **当前架构是"数据驱动"**：ETS 计算数据，C++ 负责渲染

### ⚠️ **未来可能需要暴露的接口（如果需求扩展）**

1. **多屏/分屏渲染**：
   - `setViewport(x, y, width, height)`
   - `setScissor(x, y, width, height)`

2. **后处理效果**（如果要在 C++ 侧实现）：
   - 帧缓冲区管理接口
   - 多渲染目标支持

3. **自定义纹理**（如果支持位图/立方体贴图）：
   - `uploadTexture2D(data, width, height)`
   - `uploadCubemapFace(face, data, width, height)`

4. **渲染状态控制**（如果需要精细控制）：
   - `setBlendMode(enabled, src, dst)`
   - `setDepthTest(enabled)`
   - `setCullFace(mode)`

### 📝 **建议**

**当前阶段：**
- ✅ 保持现有架构：ETS 计算矩阵 → C++ 渲染
- ✅ `MD360Director.ets:89-90` 的 `glUniformMatrix4fv` 调用**不需要恢复**
- ✅ 继续使用 `updateMVPMatrix` 接口传递矩阵

**如果未来需要更多控制：**
- 可以考虑在 `MD360RendererAPI` 中添加上述可选接口
- 但建议保持"数据驱动"的架构，避免在 ETS 侧直接操作 OpenGL

