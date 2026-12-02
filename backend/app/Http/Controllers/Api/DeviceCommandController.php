<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\DeviceCommand;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DeviceCommandController extends Controller
{
    public function pending(): JsonResponse
    {
        $commands = DB::transaction(function () {
            $items = DeviceCommand::with('order.orderItems.itemVariations')
                ->where('status', 'pending')
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            foreach ($items as $cmd) {
                if ($cmd->sent_at === null) {
                    $cmd->update(['sent_at' => now()]);
                }
            }

            return $items;
        });

        return response()->json([
            'success' => true,
            'data' => $commands->map(fn (DeviceCommand $cmd) => [
                'command_id' => $cmd->id,
                'order_id' => $cmd->order_id,
                'order_code' => $cmd->order?->order_code,
                'queue_number' => $cmd->order?->queue_number,
                'command' => $cmd->command,
                'status' => $cmd->status,
                'sent_at' => $cmd->sent_at?->toIso8601String(),
                'items' => $cmd->order?->orderItems->map(fn ($item) => [
                    'menu_id' => $item->menu_id,
                    'menu_name' => $item->menu_name,
                    'qty' => $item->qty,
                    'variations' => $item->itemVariations->map(fn ($v) => [
                        'group_name' => $v->group_name,
                        'option_name' => $v->option_name,
                    ])->values(),
                ])->values() ?? [],
            ])->values(),
        ]);
    }

    public function acknowledge(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['sometimes', 'string', 'in:executed,failed'],
        ]);

        $newStatus = $validated['status'] ?? 'executed';

        $command = DB::transaction(function () use ($id, $newStatus) {
            $cmd = DeviceCommand::with('order')->lockForUpdate()->findOrFail($id);

            $cmd->update([
                'status' => $newStatus,
                'execute_at' => now(),
            ]);

            AuditLog::create([
                'actor' => 'VENDING_DEVICE',
                'action' => 'DEVICE_COMMAND_' . strtoupper($newStatus),
                'object_type' => 'device_commands',
                'object_id' => (string) $cmd->id,
                'result' => $newStatus === 'executed' ? 'SUCCESS' : 'FAILED',
                'metadata' => [
                    'order_code' => $cmd->order?->order_code,
                    'command' => $cmd->command,
                ],
                'occurred_at' => now(),
            ]);

            return $cmd;
        });

        return response()->json([
            'success' => true,
            'data' => [
                'command_id' => $command->id,
                'status' => $command->status,
                'execute_at' => $command->execute_at?->toIso8601String(),
            ],
        ]);
    }
}
