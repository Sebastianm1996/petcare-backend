<?php

declare(strict_types=1);

function respond(mixed $data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function body(): array
{
    $raw = file_get_contents('php://input');
    if (!$raw || trim($raw) === '') return [];
    $data = json_decode($raw, true);
    if (!is_array($data)) respond(['success'=>false,'message'=>'JSON inválido'], 400);
    return $data;
}

function required(array $data, array $fields): void
{
    $missing = [];
    foreach ($fields as $field) {
        if (!array_key_exists($field, $data) || $data[$field] === '' || $data[$field] === null) $missing[] = $field;
    }
    if ($missing) respond(['success'=>false,'message'=>'Faltan campos requeridos','fields'=>$missing], 422);
}

function currentUserId(): string
{
    return $_SERVER['HTTP_X_USER_ID'] ?? getenv('DEMO_USER_ID') ?: '00000000-0000-0000-0000-000000000101';
}

function operationsId(): string
{
    return getenv('DEMO_OPERATIONS_ID') ?: '00000000-0000-0000-0000-000000000103';
}

function newUuid(): string
{
    return (string) db()->query("SELECT gen_random_uuid()::text")->fetchColumn();
}

function petExists(string $id): array
{
    $s = db()->prepare("SELECT * FROM pets WHERE id=:id AND is_active=TRUE");
    $s->execute(['id'=>$id]);
    $row = $s->fetch();
    if (!$row) respond(['success'=>false,'message'=>'Mascota no encontrada'],404);
    return $row;
}

function clinicExists(string $id): array
{
    $s = db()->prepare("SELECT * FROM clinics WHERE id=:id AND is_active=TRUE");
    $s->execute(['id'=>$id]);
    $row = $s->fetch();
    if (!$row) respond(['success'=>false,'message'=>'Clínica no encontrada'],404);
    return $row;
}

function specialtyIdByName(?string $name): ?string
{
    if (!$name) return null;
    $s = db()->prepare("SELECT id FROM specialties WHERE LOWER(name)=LOWER(:name) AND is_active=TRUE LIMIT 1");
    $s->execute(['name'=>$name]);
    return $s->fetchColumn() ?: null;
}

function primaryClinicLocation(string $clinicId): ?string
{
    $s = db()->prepare("SELECT id FROM clinic_locations WHERE clinic_id=:id AND is_active=TRUE ORDER BY is_main DESC, created_at LIMIT 1");
    $s->execute(['id'=>$clinicId]);
    return $s->fetchColumn() ?: null;
}

function frontendStatus(string $status): string
{
    return match ($status) {
        'CONFIRMED' => 'Confirmada',
        'COMPLETED' => 'Completada',
        'CANCELLED' => 'Cancelada',
        'WAITING_CLIENT_APPROVAL' => 'Pendiente aprobación',
        'WAITING_OPERATIONS','CONTACTING_CLINIC','REQUESTED' => 'Pendiente',
        'IN_PROGRESS' => 'En curso',
        'REJECTED' => 'Rechazada',
        'NO_SHOW' => 'No asistió',
        default => $status,
    };
}
