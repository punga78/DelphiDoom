{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake game for the melee    }
{  of a weapon: a scripted trace and a log of the calls                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeWeaponMeleeHost;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Weapon.Melee.Intf;

type
  /// <summary>The error of the fake game</summary>
  EFakeMeleeError = class(Exception);

  /// <summary>
  ///   ID3WeaponMeleeHost that answers the trace it is given (<c>Hit</c>) and writes every call in <c>Log</c> in the
  ///   order they come
  /// </summary>
  TD3FakeWeaponMeleeHost = class(TInterfacedObject, ID3WeaponMeleeHost)
  strict private
    FLog: TStringList;
  public
    /// <summary>gameLocal.time</summary>
    Time: Integer;
    /// <summary>The trace the next TracePoint gives</summary>
    Hit: TD3MeleeHit;
    /// <summary>The start and the end of the last TracePoint</summary>
    TraceStart, TraceEnd: TIdVec3;
    /// <summary>The answers about the entity hit</summary>
    WorldNoWeapons, HitIsActor, HitTakesDamage, HitBleeds: Boolean;
    /// <summary>The arguments of the last ApplyImpulse and Damage</summary>
    LastImpulse, LastDamageDir: TIdVec3;
    LastDamageLocation: Integer;
    /// <summary>The value given to the thread; -1 before</summary>
    Returned: Integer;
    constructor Create;
    destructor Destroy; override;
    /// <summary>The calls, one per line</summary>
    property Log: TStringList read FLog;
    function GetTime: Integer;
    function TracePoint(const AStart, AEnd: TIdVec3): TD3MeleeHit;
    function NoWeapons: Boolean;
    function IsActorOrAttachment(const AEntity: TObject): Boolean;
    procedure ApplyImpulse(const AEntity: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    function TakesDamage(const AEntity: TObject): Boolean;
    procedure Damage(const AEntity: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const ALocation: Integer);
    function Bleeds(const AEntity: TObject): Boolean;
    procedure AddDamageEffect(const AEntity: TObject; const ATrace: TCollisionTrace; const AImpulse: TIdVec3;
      const ADamageDefName: AnsiString);
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString);
    procedure StartBodySound(const AShaderName: AnsiString);
    procedure WeaponFireFeedback(const AWeaponDef: TIdDict);
    procedure ReturnInt(const AValue: Integer);
    procedure Error(const AText: AnsiString);
  end;

implementation

constructor TD3FakeWeaponMeleeHost.Create;
begin
  inherited Create;
  FLog := TStringList.Create;
  Hit.Trace := Default(TCollisionTrace);
  Hit.Trace.Fraction := 1.0;
  Hit.Entity := nil;
  Returned := -1;
end;

destructor TD3FakeWeaponMeleeHost.Destroy;
begin
  FLog.Free;
  inherited Destroy;
end;

function TD3FakeWeaponMeleeHost.GetTime: Integer;
begin
  Result := Time;
end;

function TD3FakeWeaponMeleeHost.TracePoint(const AStart, AEnd: TIdVec3): TD3MeleeHit;
begin
  TraceStart := AStart;
  TraceEnd := AEnd;
  FLog.Add('trace');
  Result := Hit;
end;

function TD3FakeWeaponMeleeHost.NoWeapons: Boolean;
begin
  Result := WorldNoWeapons;
end;

function TD3FakeWeaponMeleeHost.IsActorOrAttachment(const AEntity: TObject): Boolean;
begin
  Result := HitIsActor;
end;

procedure TD3FakeWeaponMeleeHost.ApplyImpulse(const AEntity: TObject; const AId: Integer;
  const APoint, AImpulse: TIdVec3);
begin
  LastImpulse := AImpulse;
  FLog.Add('impulse');
end;

function TD3FakeWeaponMeleeHost.TakesDamage(const AEntity: TObject): Boolean;
begin
  Result := HitTakesDamage;
end;

procedure TD3FakeWeaponMeleeHost.Damage(const AEntity: TObject; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const ALocation: Integer);
begin
  LastDamageDir := ADir;
  LastDamageLocation := ALocation;
  FLog.Add('damage ' + string(ADamageDefName));
end;

function TD3FakeWeaponMeleeHost.Bleeds(const AEntity: TObject): Boolean;
begin
  Result := HitBleeds;
end;

procedure TD3FakeWeaponMeleeHost.AddDamageEffect(const AEntity: TObject; const ATrace: TCollisionTrace;
  const AImpulse: TIdVec3; const ADamageDefName: AnsiString);
begin
  FLog.Add('effect ' + string(ADamageDefName));
end;

procedure TD3FakeWeaponMeleeHost.ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single;
  const AParallel: Boolean; const ASize: Single; const AMaterial: AnsiString);
begin
  FLog.Add('decal ' + string(AMaterial));
end;

procedure TD3FakeWeaponMeleeHost.StartBodySound(const AShaderName: AnsiString);
begin
  FLog.Add('sound ' + string(AShaderName));
end;

procedure TD3FakeWeaponMeleeHost.WeaponFireFeedback(const AWeaponDef: TIdDict);
begin
  FLog.Add('feedback');
end;

procedure TD3FakeWeaponMeleeHost.ReturnInt(const AValue: Integer);
begin
  Returned := AValue;
  FLog.Add('return ' + IntToStr(AValue));
end;

procedure TD3FakeWeaponMeleeHost.Error(const AText: AnsiString);
begin
  raise EFakeMeleeError.Create(string(AText));
end;

end.
