/**
 * Created by hzqiujiadi on 16/10/13.
 * hzqiujiadi ashqalcn@gmail.com
 */

import { CardboardMotionStrategy } from './CardboardMotionStrategy';
import { InteractiveModeManagerParams } from './AbsInteractiveStrategy';
import { MD360Director } from '../../MD360Director';

/**
 * Cardboard运动+触摸交互策略类
 */
export class CardboardMTStrategy extends CardboardMotionStrategy {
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
    console.log(`xxx789-06 [CardboardMTStrategy.handleDrag] 开始处理: distanceX=${distanceX}, distanceY=${distanceY}`);
    
    const density = CardboardMTStrategy.getDensity();
    const scaledX = -distanceX / density * CardboardMTStrategy.sDamping;
    const scaledY = -distanceY / density * CardboardMTStrategy.sDamping;
    
    console.log(`xxx789-07 [CardboardMTStrategy] 缩放后: scaledX=${scaledX}, scaledY=${scaledY}, density=${density}, damping=${CardboardMTStrategy.sDamping}`);
    
    // 更新 TypeScript 层（普通模式使用）
    const directors = this.getDirectorList();
    console.log(`xxx789-08 [CardboardMTStrategy] Director数量: ${directors.length}`);
    for (const director of directors) {
      const oldDeltaX = director.getDeltaX();
      const oldDeltaY = director.getDeltaY();
      director.setDeltaX(oldDeltaX + scaledX);
      director.setDeltaY(oldDeltaY + scaledY);
      console.log(`xxx789-09 [CardboardMTStrategy] 更新Director: oldDelta=(${oldDeltaX}, ${oldDeltaY}), newDelta=(${oldDeltaX + scaledX}, ${oldDeltaY + scaledY})`);
    }
    
    // 同时传递到 C++ 层（VR 模式使用）
    const params = this.getParams();
    console.log(`xxx789-10 [CardboardMTStrategy] params存在=${!!params}, napi存在=${!!params?.napi}, updateTouchDelta函数存在=${typeof params?.napi?.updateTouchDelta === 'function'}`);
    if (params?.napi && typeof params.napi.updateTouchDelta === 'function') {
      console.log(`xxx789-11 [CardboardMTStrategy] 调用napi.updateTouchDelta(${scaledX}, ${scaledY})`);
      params.napi.updateTouchDelta(scaledX, scaledY);
      console.log(`xxx789-12 [CardboardMTStrategy] napi.updateTouchDelta调用完成`);
    } else {
      console.error(`xxx789-ERROR [CardboardMTStrategy] 无法调用napi.updateTouchDelta!`);
    }
    
    return false;
  }
}

