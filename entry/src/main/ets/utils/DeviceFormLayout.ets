/*
 * HomoHome — 2in1 设备形态自适应布局。
 *
 * 电脑形态（自由窗口）使用侧边导航；平板形态使用平板分栏布局。
 * 仅在用户开启“随设备形态自动切换”且当前设备为 2in1 时生效。
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { AppSettingsStore } from '../storage/AppSettingsStore';

export const AUTO_DEVICE_FORM_KEY: string = 'autoDeviceForm';

export function defaultAutoDeviceForm(is2in1: boolean): boolean {
  return is2in1;
}

export function applyAutoDeviceFormLayout(
  is2in1: boolean,
  autoDeviceForm: boolean,
  inFreeWindowMode: boolean
): void {
  if (!is2in1 || !autoDeviceForm) {
    return;
  }
  if (inFreeWindowMode) {
    // 电脑形态：侧栏布局；与手动开启侧边导航时保持一致，关闭互斥的平滑切换。
    AppStorage.setOrCreate('pcLayoutEnabled', true);
    AppStorage.setOrCreate('autoMultiColumn', false);
    AppStorage.setOrCreate('homeSmoothSwitch', false);
    AppSettingsStore.setBoolean('pcLayoutEnabled', true);
    AppSettingsStore.setBoolean('autoMultiColumn', false);
    AppSettingsStore.setBoolean('homeSmoothSwitch', false);
    return;
  }
  // 平板形态：取消侧栏，启用宽屏自动多栏（左侧列表、右侧详情）。
  AppStorage.setOrCreate('pcLayoutEnabled', false);
  AppStorage.setOrCreate('autoMultiColumn', true);
  AppStorage.setOrCreate('dualColumnMode', false);
  AppSettingsStore.setBoolean('pcLayoutEnabled', false);
  AppSettingsStore.setBoolean('autoMultiColumn', true);
  AppSettingsStore.setBoolean('dualColumnMode', false);
}
