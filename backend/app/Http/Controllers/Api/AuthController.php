<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Operator;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(Request $request)
    {
        $data = $request->validate([
            'username' => 'required|string',
            'password' => 'required|string',
        ]);

        $operator = Operator::where('username', $data['username'])->first();

        if (!$operator || !Hash::check($data['password'], $operator->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Username atau password salah.',
            ], 401);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'id'       => $operator->id,
                'name'     => $operator->name,
                'username' => $operator->username,
                'token'    => $operator->createToken('operator-mobile')->plainTextToken,
            ],
        ]);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json(['success' => true]);
    }
}