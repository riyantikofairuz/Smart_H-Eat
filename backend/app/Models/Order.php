<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Order extends Model
{
    use HasFactory;

    protected $fillable = [
        'order_code',
        'menu_id',
        'menu_name',
        'queue_number',
        'total_amount',
        'status',
        'expired_at',
        'paid_at',
    ];

    protected $casts = [
        'menu_id' => 'integer',
        'queue_number' => 'integer',
        'total_amount' => 'integer',
        'expired_at' => 'datetime',
        'paid_at' => 'datetime',
    ];

    public function menu()
    {
        return $this->belongsTo(Menu::class);
    }

    public function payment()
    {
        return $this->hasOne(Payment::class);
    }

    public function paymentLogs()
    {
        return $this->hasMany(PaymentLog::class);
    }

    public function deviceCommands()
    {
        return $this->hasMany(DeviceCommand::class);
    }
}
