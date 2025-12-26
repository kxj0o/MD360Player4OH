/**
 * Created by hzqiujiadi on 16/3/19.
 * hzqiujiadi ashqalcn@gmail.com
 */

import { IModeStrategy } from './IModeStrategy';
import { MDGLHandler } from '../common/MDGLHandler';
import { MDMainHandler } from '../common/MDMainHandler';
import { VRUtil } from '../common/VRUtil';

import { Context } from '../../../google/android/apps/muzei/render/ViewTypes';

// TODO: 当相关类型迁移后，取消注释并删除类型占位符
// import { MDVRLibrary } from '../MDVRLibrary';

export interface INotSupportCallback {
  onNotSupport(mode: number): void;
}

/**
 * 模式管理器抽象类
 */
export abstract class ModeManager<T extends IModeStrategy> {
  private mMode: number;
  private mStrategy: T | null = null;
  private mCallback: INotSupportCallback | null = null;
  private mGLHandler: MDGLHandler;

  constructor(mode: number, handler: MDGLHandler) {
    this.mGLHandler = handler;
    this.mMode = mode;
  }

  /**
   * 必须在创建实例后调用
   * @param context 上下文
   * @param callback 不支持回调
   */
  prepare(context: Context, callback: INotSupportCallback | null): void {
    this.mCallback = callback;
    this.initMode(context, this.mMode);
  }

  /**
   * 创建策略（子类实现）
   * @param mode 模式
   */
  protected abstract createStrategy(mode: number): T;

  /**
   * 获取模式列表（子类实现）
   */
  protected abstract getModes(): number[];

  private initMode(context: Context, mode: number): void {
    if (this.mStrategy != null) {
      this.off(context);
    }
    this.mStrategy = this.createStrategy(mode);
    if (!this.mStrategy.isSupport(context)) {
      MDMainHandler.sharedHandler().post(() => {
        if (this.mCallback != null) {
          this.mCallback.onNotSupport(mode);
        }
      });
      return;
    }

    // 确保策略已设置后再调用on
    // 注意：mStrategy在这里已经更新，getVisibleSize()应该能立即返回新值
    this.on(context);
    
    // 添加调试日志
    console.log('ModeManager.initMode: mode=', mode, 'strategy=', this.mStrategy?.constructor?.name);
  }

  /**
   * 切换模式（切换到下一个模式）
   * @param context 上下文
   */
  switchToNextMode(context: Context): void {
    const modes = this.getModes();
    const mode = this.getMode();
    const index = modes.indexOf(mode);
    const nextIndex = (index + 1) % modes.length;
    const nextMode = modes[nextIndex];

    this.switchMode(context, nextMode);
  }

  /**
   * 切换到指定模式
   * @param context 上下文
   * @param mode 模式
   */
  switchMode(context: Context, mode: number): void {
    if (mode === this.getMode()) {
      console.log('ModeManager.switchMode: mode unchanged, skipping', mode);
      return;
    }
    console.log('ModeManager.switchMode: switching from', this.getMode(), 'to', mode);
    this.mMode = mode;
    this.initMode(context, this.mMode);
  }

  /**
   * 开启策略
   * @param context 上下文
   */
  on(context: Context): void {
    VRUtil.checkMainThread("strategy on must call from main thread!");

    const tmpStrategy = this.mStrategy;
    if (tmpStrategy != null && tmpStrategy.isSupport(context)) {
      this.getGLHandler().post(() => {
        tmpStrategy.turnOnInGL(context);
      });
    }
  }

  /**
   * 关闭策略
   * @param context 上下文
   */
  off(context: Context): void {
    VRUtil.checkMainThread("strategy off must call from main thread!");

    const tmpStrategy = this.mStrategy;
    if (tmpStrategy != null && tmpStrategy.isSupport(context)) {
      this.getGLHandler().post(() => {
        tmpStrategy.turnOffInGL(context);
      });
    }
  }

  /**
   * 获取策略
   */
  protected getStrategy(): T | null {
    return this.mStrategy;
  }

  /**
   * 获取当前模式
   */
  getMode(): number {
    return this.mMode;
  }

  /**
   * 获取GL处理器
   */
  getGLHandler(): MDGLHandler {
    return this.mGLHandler;
  }

  /**
   * 销毁方法，清理所有引用防止内存泄漏
   */
  destroy(): void {
    this.mStrategy = null;
    this.mCallback = null;
  }
}

