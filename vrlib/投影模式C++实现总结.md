# 投影模式 C++ 实现总结

## 一、实现概述

已成功实现方案一：在 C++ 侧实现多种 3D 对象，支持投影模式切换功能。

## 二、实现内容

### 2.1 MDObject3D 类扩展

#### 新增方法

1. **LoadDome(float degree, bool isUpper)**
   - 加载圆顶几何体
   - 支持 180° 和 230° 视角
   - 支持上半球和下半球模式

2. **LoadCube()**
   - 加载立方体几何体
   - 用于立方体贴图投影

3. **SetProjectionType(ProjectionType type)**
   - 便捷方法，根据类型自动加载对应几何体

4. **ClearData()**
   - 清空当前几何体数据
   - 在切换模式时调用

#### 新增枚举

```cpp
enum ProjectionType {
    SPHERE = 201,
    DOME180 = 202,
    DOME230 = 203,
    DOME180_UPPER = 204,
    DOME230_UPPER = 205,
    CUBE = 214
};
```

### 2.2 几何体生成算法

#### GenerateDome
- 参考 Android `MDDome3D.generateDome()` 实现
- 支持自定义角度和上下半球
- 使用球面坐标生成圆顶网格

#### GenerateCube
- 生成立方体几何体
- 6 个面，每个面 2 个三角形
- 使用索引缓冲区优化

### 2.3 渲染器接口扩展

#### md_renderer.h / md_renderer.cc

```cpp
virtual void SetProjectionMode(int mode) override;
void UpdateProjectionModeIfNeeded();  // 在 GL 线程中更新
```

**实现特点：**
- 使用标记机制（`pending_projection_mode_change_`）
- 在 GL 线程中安全更新 3D 对象
- 自动销毁旧对象，创建新对象

### 2.4 NAPI 接口

#### napi_init.cpp

```cpp
static napi_value SetProjectionMode(napi_env env, napi_callback_info info);
```

**注册：**
```cpp
{ "setProjectionMode", nullptr, SetProjectionMode, ... }
```

### 2.5 ETS 层集成

#### MDVRLibrary.ets

```typescript
switchProjectionMode(context: Context, mode: number): void {
  this.mProjectionModeManager?.switchMode(context, mode);
  
  // 通知 C++ 侧切换投影模式
  if (this.mNapi) {
    this.mNapi.setProjectionMode(mode);
  }
}
```

#### TypeScript 定义

```typescript
// Index.d.ts
setProjectionMode(mode: number): void;
```

## 三、支持的模式

| 模式 | 常量值 | 实现状态 |
|------|--------|---------|
| SPHERE | 201 | ✅ 已实现 |
| DOME180 | 202 | ✅ 已实现 |
| DOME230 | 203 | ✅ 已实现 |
| DOME180_UPPER | 204 | ✅ 已实现 |
| DOME230_UPPER | 205 | ✅ 已实现 |
| CUBE | 214 | ✅ 已实现 |

## 四、数据流

```
用户点击切换投影模式
    ↓
VideoPlayerPage.switchProjectionMode(mode)
    ↓
MDVRLibrary.switchProjectionMode(context, mode)
    ↓
1. ETS 层：ProjectionModeManager.switchMode()  // 更新 ETS 层状态
2. NAPI：mNapi.setProjectionMode(mode)         // 通知 C++ 层
    ↓
C++ 层：MD360RendererPrivate::SetProjectionMode(mode)
    ↓
标记 pending_projection_mode_change_ = true
    ↓
OnDrawFrame() 调用 UpdateProjectionModeIfNeeded()
    ↓
在 GL 线程中：
  1. 销毁旧的 object3d_
  2. 创建新的 MDObject3D
  3. 根据模式调用 LoadSphere/LoadDome/LoadCube
    ↓
后续渲染使用新的几何体
```

## 五、关键实现细节

### 5.1 线程安全

- **SetProjectionMode**：使用 `mutex_` 保护，标记需要更新
- **UpdateProjectionModeIfNeeded**：在 GL 线程中执行，安全更新 3D 对象
- **OnDrawFrame**：在 GL 线程中调用，确保 OpenGL 操作在正确线程

### 5.2 资源管理

- 切换模式时自动销毁旧的 VBO/IBO
- 使用 `std::shared_ptr` 管理对象生命周期
- `ClearData()` 确保数据清空后再加载新数据

### 5.3 几何体参数

- **球体**：radius=18, rings=75, sectors=150
- **圆顶**：radius=18, sectors=150, degree=180/230
- **立方体**：size=18（与球体半径一致）

## 六、测试建议

### 6.1 功能测试

1. **球体投影（SPHERE）**
   - 验证 360 度全景正常显示
   - 检查纹理映射是否正确

2. **圆顶投影（DOME180/DOME230）**
   - 验证视角范围是否正确
   - 检查上下半球模式

3. **立方体投影（CUBE）**
   - 验证立方体几何体是否正确
   - 检查纹理映射

### 6.2 性能测试

- 切换模式时的帧率
- 内存使用情况
- GPU 资源占用

### 6.3 边界测试

- 快速连续切换模式
- 在视频播放时切换模式
- 多线程并发调用

## 七、已知限制

1. **当前实现**
   - 只实现了基础的几何体生成
   - 纹理坐标映射可能需要根据实际内容调整

2. **未实现的功能**
   - 立体球体投影（STEREO_SPHERE）
   - 多鱼眼投影（MULTI_FISH_EYE）
   - 平面投影（PLANE_FIT/CROP/FULL）

## 八、后续优化建议

1. **性能优化**
   - 缓存常用几何体，避免重复生成
   - 使用对象池管理 3D 对象

2. **功能扩展**
   - 实现其他投影模式
   - 支持自定义几何体参数

3. **代码优化**
   - 提取几何体生成算法到独立工具类
   - 添加单元测试

## 九、文件修改清单

### C++ 文件

1. ✅ `vrlib/src/main/cpp/vrlib/md_object_3d.h` - 扩展类定义
2. ✅ `vrlib/src/main/cpp/vrlib/md_object_3d.cc` - 实现 Dome 和 Cube 生成
3. ✅ `vrlib/src/main/cpp/vrlib/md_renderer.h` - 添加接口
4. ✅ `vrlib/src/main/cpp/vrlib/md_renderer.cc` - 实现投影模式切换
5. ✅ `vrlib/src/main/cpp/vrlib/md_vr_library.h` - 添加接口
6. ✅ `vrlib/src/main/cpp/vrlib/md_vr_library.cc` - 实现接口转发
7. ✅ `vrlib/src/main/cpp/napi_init.cpp` - 添加 NAPI 接口

### ETS/TypeScript 文件

8. ✅ `vrlib/src/main/cpp/types/libmd360player/Index.d.ts` - 添加类型定义
9. ✅ `vrlib/src/main/ets/asha/vrlib/MDVRLibrary.ets` - 添加调用

## 十、总结

✅ **已完成**：在 C++ 侧实现了多种 3D 对象（球体、圆顶、立方体）
✅ **已完成**：实现了投影模式切换功能
✅ **已完成**：ETS 层和 C++ 层完整集成

**下一步**：测试验证功能，根据实际使用情况优化性能。

