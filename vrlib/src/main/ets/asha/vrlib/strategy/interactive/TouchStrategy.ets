/**
 * Created by hzqiujiadi on 16/3/19.
 * hzqiujiadi ashqalcn@gmail.com
 */

import { AbsInteractiveStrategy, InteractiveModeManagerParams } from './AbsInteractiveStrategy';
import { MD360Director } from '../../MD360Director';
import { Context } from '../../../../google/android/apps/muzei/render/ViewTypes';

// type Context = any;

/**
 * 触摸交互策略类
 */
export class TouchStrategy extends AbsInteractiveStrategy {
  private static readonly sDamping: number = 0.2;
  private static readonly TAG: string = "TouchStrategy";

  // 在鸿蒙中，需要获取屏幕密度
  private static getDensity(): number {
    // 占位实现，实际应该从系统获取
    return 1.0;
  }

  constructor(params: InteractiveModeManagerParams) {
    super(params);
  }

  onResume(context: Context): void {
    // 空实现
  }

  onPause(context: Context): void {
    // 空实现
  }

  handleDrag(distanceX: number, distanceY: number): boolean {
    console.log(`xxx789-13 [TouchStrategy.handleDrag] 开始处理: distanceX=${distanceX}, distanceY=${distanceY}`);
    
    const density = TouchStrategy.getDensity();
    const scaledX = distanceX / density * TouchStrategy.sDamping;
    const scaledY = distanceY / density * TouchStrategy.sDamping;
    
    console.log(`xxx789-14 [TouchStrategy] 缩放后: scaledX=${scaledX}, scaledY=${scaledY}, density=${density}, damping=${TouchStrategy.sDamping}`);
    
    // 更新 TypeScript 层（普通模式使用）
    const directors = this.getDirectorList();
    console.log(`xxx789-15 [TouchStrategy] Director数量: ${directors.length}`);
    for (const director of directors) {
      const oldDeltaX = director.getDeltaX();
      const oldDeltaY = director.getDeltaY();
      const newDeltaX = oldDeltaX - scaledX;
      const newDeltaY = oldDeltaY - scaledY;
      director.setDeltaX(newDeltaX);
      director.setDeltaY(newDeltaY);
      console.log(`xxx789-16 [TouchStrategy] 更新Director: oldDelta=(${oldDeltaX}, ${oldDeltaY}), newDelta=(${newDeltaX}, ${newDeltaY})`);
    }
    
    // 同时传递到 C++ 层（VR 模式使用）
    const params = this.getParams();
    console.log(`xxx789-17 [TouchStrategy] params存在=${!!params}, napi存在=${!!params?.napi}, updateTouchDelta函数存在=${typeof params?.napi?.updateTouchDelta === 'function'}`);
    if (params?.napi && typeof params.napi.updateTouchDelta === 'function') {
      console.log(`xxx789-18 [TouchStrategy] 调用napi.updateTouchDelta(${-scaledX}, ${-scaledY})`);
      params.napi.updateTouchDelta(-scaledX, -scaledY);
      console.log(`xxx789-19 [TouchStrategy] napi.updateTouchDelta调用完成`);
    } else {
      console.error(`xxx789-ERROR [TouchStrategy] 无法调用napi.updateTouchDelta!`);
    }
    
    return false;
  }

  onOrientationChanged(context: Context): void {
    // 空实现
  }

  turnOnInGL(context: Context): void {
    for (const director of this.getDirectorList()) {
      director.reset();
    }
  }

  turnOffInGL(context: Context): void {
    // 空实现
  }

  isSupport(context: Context): boolean {
    return true;
  }
}

