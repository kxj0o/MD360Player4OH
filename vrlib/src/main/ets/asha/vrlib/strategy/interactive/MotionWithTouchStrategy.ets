/**
 * Created by hzqiujiadi on 16/6/10.
 * hzqiujiadi ashqalcn@gmail.com
 */

import { MotionStrategy } from './MotionStrategy';
import { InteractiveModeManagerParams } from './AbsInteractiveStrategy';
import { MD360Director } from '../../MD360Director';

/**
 * 运动+触摸交互策略类
 */
export class MotionWithTouchStrategy extends MotionStrategy {
  private static readonly sDamping: number = 0.2;

  // 在鸿蒙中，需要获取屏幕密度
  private static getDensity(): number {
    // 占位实现，实际应该从系统获取
    return 1.0;
  }

  constructor(params: InteractiveModeManagerParams) {
    super(params);
  }

  override handleDrag(distanceX: number, distanceY: number): boolean {
    console.log(`xxx789-30 [MotionWithTouchStrategy.handleDrag] 开始处理: distanceX=${distanceX}, distanceY=${distanceY}`);
    
    const density = MotionWithTouchStrategy.getDensity();
    const scaledX = -distanceX / density * MotionWithTouchStrategy.sDamping;
    const scaledY = -distanceY / density * MotionWithTouchStrategy.sDamping;
    
    console.log(`xxx789-31 [MotionWithTouchStrategy] 缩放后: scaledX=${scaledX}, scaledY=${scaledY}`);
    
    // 更新 TypeScript 层（普通模式使用）
    for (const director of this.getDirectorList()) {
      director.setDeltaX(director.getDeltaX() + scaledX);
      director.setDeltaY(director.getDeltaY() + scaledY);
    }
    
    // 同时传递到 C++ 层（VR 模式使用）
    const params = this.getParams();
    console.log(`xxx789-32 [MotionWithTouchStrategy] napi存在=${!!params?.napi}, updateTouchDelta存在=${typeof params?.napi?.updateTouchDelta === 'function'}`);
    if (params?.napi && typeof params.napi.updateTouchDelta === 'function') {
      console.log(`xxx789-33 [MotionWithTouchStrategy] 调用napi.updateTouchDelta(${scaledX}, ${scaledY})`);
      params.napi.updateTouchDelta(scaledX, scaledY);
      console.log(`xxx789-34 [MotionWithTouchStrategy] napi.updateTouchDelta调用完成`);
    } else {
      console.error(`xxx789-ERROR [MotionWithTouchStrategy] 无法调用napi.updateTouchDelta!`);
    }
    
    return false;
  }
}

