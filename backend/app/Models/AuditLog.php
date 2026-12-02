<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AuditLog extends Model
{
    protected $fillable = [
        'operator_id',
        'actor',
        'action',
        'object_type',
        'object_id',
        'result',
        'metadata',
        'occurred_at',
    ];

    protected function casts(): array
    {
        return [
            'metadata' => 'array',
            'occurred_at' => 'datetime',
        ];
    }

    public function operator()
    {
        return $this->belongsTo(Operator::class);
    }
}
