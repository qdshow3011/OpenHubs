<?php

namespace App\Observers;

use App\Jobs\NodeUserSyncJob;
use App\Models\User;
use App\Services\TrafficResetService;

class UserObserver
{
  public bool $afterCommit = true;

  public function __construct(
    private readonly TrafficResetService $trafficResetService
  ) {
  }

  public function updated(User $user): void
  {
    // With $afterCommit = true, isDirty() is always false after commit.
    // Use wasChanged() to detect what was actually modified.
    $syncFields = ['group_id', 'group_ids', 'uuid', 'speed_limit', 'device_limit', 'banned', 'expired_at', 'transfer_enable', 'u', 'd', 'plan_id'];
    $needsSync = $user->wasChanged($syncFields);
    // 多选：被移出的组 = 旧选择 - 新选择，逐组通知节点移除该用户；
    // 仍保留的组与新增组由 notifyUserChanged 按并集推送。
    $removedGroupIds = [];
    if ($user->wasChanged(['group_id', 'group_ids'])) {
      $oldRaw = $user->getOriginal('group_ids');
      $oldIds = $oldRaw !== null
        ? User::normalizeGroupIds(is_array($oldRaw) ? $oldRaw : json_decode((string) $oldRaw, true))
        : ($user->getOriginal('group_id') ? [(int) $user->getOriginal('group_id')] : []);
      $removedGroupIds = array_values(array_diff($oldIds, $user->groupIds()));
    }

    if ($user->wasChanged(['plan_id', 'expired_at'])) {
      $this->recalculateNextResetAt($user);
    }

    if ($needsSync) {
      NodeUserSyncJob::dispatch($user->id, 'updated', null, $removedGroupIds);
    }
  }

  public function created(User $user): void
  {
    $this->recalculateNextResetAt($user);
    NodeUserSyncJob::dispatch($user->id, 'created');
  }

  public function deleted(User $user): void
  {
    $groupIds = $user->groupIds();
    if ($groupIds) {
      NodeUserSyncJob::dispatch($user->id, 'deleted', null, $groupIds);
    }
  }

  /**
   * 根据当前用户状态重新计算 next_reset_at
   */
  private function recalculateNextResetAt(User $user): void
  {
    $user->refresh();
    User::withoutEvents(function () use ($user) {
      $nextResetTime = $this->trafficResetService->calculateNextResetTime($user);
      $user->next_reset_at = $nextResetTime?->timestamp;
      $user->save();
    });
  }
}
