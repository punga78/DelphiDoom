{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a trace of the shots that    }
{  stops at a given fraction and writes down its points                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeFlashTrace;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>The world of the shots reduced to Translation: it stops at <c>Fraction</c> of the way</summary>
  TD3FakeFlashTrace = class(TInterfacedObject, ID3ShotWorld)
  strict private
    FFraction: Single;
    FLastStart: TIdVec3;
    FLastEnd: TIdVec3;
    FLastMask: Integer;
    FLastPass: TObject;
  public
    /// <summary>A trace that goes all the way</summary>
    constructor Create;
    /// <inheritdoc/>
    function GetTime: Integer;
    /// <inheritdoc/>
    function RandomFloat: Single;
    /// <inheritdoc/>
    function CRandomFloat: Single;
    /// <inheritdoc/>
    function SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
    /// <inheritdoc/>
    function FindEntityDefDict(const ADefName: AnsiString): TIdDict;
    /// <inheritdoc/>
    function Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
      const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
    /// <inheritdoc/>
    function CreateBoxModel(const ABounds: TGeoBounds): TObject;
    /// <inheritdoc/>
    function DescribeTarget(const AEntity: TObject): TD3AimTarget;
    /// <inheritdoc/>
    procedure Warning(const AText: AnsiString);
    /// <inheritdoc/>
    procedure Error(const AText: AnsiString);
    /// <summary>Where the traces stop, from 0 (at the start) to 1 (at the end)</summary>
    property Fraction: Single read FFraction write FFraction;
    /// <summary>The start of the last trace</summary>
    property LastStart: TIdVec3 read FLastStart;
    /// <summary>The end of the last trace</summary>
    property LastEnd: TIdVec3 read FLastEnd;
    /// <summary>The content mask of the last trace</summary>
    property LastMask: Integer read FLastMask;
    /// <summary>The entity the last trace skipped</summary>
    property LastPass: TObject read FLastPass;
  end;

implementation

uses
  System.SysUtils;

constructor TD3FakeFlashTrace.Create;
begin
  inherited Create;
  FFraction := 1;
end;

function TD3FakeFlashTrace.GetTime: Integer;
begin
  Result := 0;
end;

function TD3FakeFlashTrace.RandomFloat: Single;
begin
  Result := 0;
end;

function TD3FakeFlashTrace.CRandomFloat: Single;
begin
  Result := 0;
end;

function TD3FakeFlashTrace.SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
begin
  Result := nil;
end;

function TD3FakeFlashTrace.FindEntityDefDict(const ADefName: AnsiString): TIdDict;
begin
  Result := nil;
end;

function TD3FakeFlashTrace.Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
  const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
begin
  FLastStart := AStart;
  FLastEnd := AEnd;
  FLastMask := AContentMask;
  FLastPass := APassEntity;
  Result.Fraction := FFraction;
  Result.EndPos := AStart + (AEnd - AStart) * FFraction;
  Result.Entity := nil;
end;

function TD3FakeFlashTrace.CreateBoxModel(const ABounds: TGeoBounds): TObject;
begin
  Result := nil;
end;

function TD3FakeFlashTrace.DescribeTarget(const AEntity: TObject): TD3AimTarget;
begin
  Result := Default(TD3AimTarget);
end;

procedure TD3FakeFlashTrace.Warning(const AText: AnsiString);
begin
  // the flash does not warn
end;

procedure TD3FakeFlashTrace.Error(const AText: AnsiString);
begin
  raise Exception.Create(string(AText));
end;

end.
