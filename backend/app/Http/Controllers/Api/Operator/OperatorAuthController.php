<?php

namespace App\Http\Controllers\Api\Operator;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Operator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class OperatorAuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'username' => ['required', 'string'],
            'password' => ['required', 'string'],
        ]);

        $username = trim($validated['username']);
        $operator = Operator::where('username', $username)->first();

        if (! $operator || ! Hash::check($validated['password'], $operator->password)) {
            AuditLog::create([
                'operator_id' => $operator?->id,
                'actor' => $username,
                'action' => 'OPERATOR_LOGIN',
                'object_type' => 'operators',
                'object_id' => $operator ? (string) $operator->id : null,
                'result' => 'FAILED',
                'metadata' => ['ip' => $request->ip()],
                'occurred_at' => now(),
            ]);

            return response()->json([
                'success' => false,
                'message' => 'Username atau password salah.',
            ], 401);
        }

        $token = $operator->createToken('operator-mobile')->plainTextToken;

        AuditLog::create([
            'operator_id' => $operator->id,
            'actor' => $operator->username,
            'action' => 'OPERATOR_LOGIN',
            'object_type' => 'operators',
            'object_id' => (string) $operator->id,
            'result' => 'SUCCESS',
            'metadata' => ['ip' => $request->ip()],
            'occurred_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Login operator berhasil.',
            'data' => [
                'id' => $operator->id,
                'operator_id' => $operator->id,
                'name' => $operator->name,
                'username' => $operator->username,
                'role' => $operator->username === 'admin' ? 'Administrator' : 'Operator Lapangan & Mesin',
                'token' => $token,
            ],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user instanceof Operator) {
            $user->currentAccessToken()?->delete();

            AuditLog::create([
                'operator_id' => $user->id,
                'actor' => $user->username,
                'action' => 'OPERATOR_LOGOUT',
                'object_type' => 'operators',
                'object_id' => (string) $user->id,
                'result' => 'SUCCESS',
                'occurred_at' => now(),
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $user->id,
                'operator_id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'role' => $user->username === 'admin' ? 'Administrator' : 'Operator Lapangan & Mesin',
            ],
        ]);
    }
}
