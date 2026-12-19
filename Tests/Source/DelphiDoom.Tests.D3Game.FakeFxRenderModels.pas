{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake of the render models  }
{  of the effects                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeFxRenderModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.FxRenderModels.Intf;

type
  /// <summary>
  ///   The render models of the effects in memory: <c>rig.prt</c> is a model of no surfaces, every other name has
  ///   none; the calls are written down with the time of the game (the clock is set after the rig is made)
  /// </summary>
  TD3FakeFxRenderModels = class(TInterfacedObject, ID3FxRenderModels)
  public
    type
      /// <summary>What the fake was asked</summary>
      TCallKind = (FxAdd, FxUpdate, FxFree);

      /// <summary>A call to the fake: the kind, the handle, the parameters and the time of the game</summary>
      TCall = record
        Kind: TCallKind;
        Handle: Integer;
        Parms: TD3RenderEntityParms;
        Time: Integer;
      end;
  strict private
    FModel: ID3RenderModel;
    FCalls: TList<TCall>;
    FFinds: Integer;
    FNextHandle: Integer;
    FClock: TFunc<Integer>;
    procedure AddCall(const AKind: TCallKind; const AHandle: Integer; const AParms: TD3RenderEntityParms);
  public
    /// <summary>A fake with no calls</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The model of <c>rig.prt</c>, nil for another name</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
    /// <summary>Writes the call down; the handles are 10, 11, ...</summary>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>Writes the call down</summary>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>Writes the call down</summary>
    procedure FreeEntityDef(const AHandle: Integer);
    /// <summary>The number of calls of a kind</summary>
    function Count(const AKind: TCallKind): Integer;
    /// <summary>The calls in their order</summary>
    property Calls: TList<TCall> read FCalls;
    /// <summary>The calls of FindModel</summary>
    property Finds: Integer read FFinds;
    /// <summary>The model of rig.prt</summary>
    property Model: ID3RenderModel read FModel;
    /// <summary>The time of the game written with every call</summary>
    property Clock: TFunc<Integer> read FClock write FClock;
  end;

implementation

uses
  DelphiDoom.D3Render.SurfaceModel;

const
  SRigModel = 'rig.prt';
  FIRST_HANDLE = 10;

{ TD3FakeFxRenderModels }

constructor TD3FakeFxRenderModels.Create;
begin
  inherited Create;
  FModel := TD3SurfaceModel.Create(SRigModel, []);
  FCalls := TList<TCall>.Create;
  FNextHandle := FIRST_HANDLE;
end;

destructor TD3FakeFxRenderModels.Destroy;
begin
  FCalls.Free;
  inherited Destroy;
end;

procedure TD3FakeFxRenderModels.AddCall(const AKind: TCallKind; const AHandle: Integer;
  const AParms: TD3RenderEntityParms);
var
  LCall: TCall;
begin
  LCall.Kind := AKind;
  LCall.Handle := AHandle;
  LCall.Parms := AParms;
  LCall.Time := -1;
  if Assigned(FClock) then
    LCall.Time := FClock();
  FCalls.Add(LCall);
end;

function TD3FakeFxRenderModels.FindModel(const AName: AnsiString): ID3RenderModel;
begin
  Inc(FFinds);
  if AName = SRigModel then
    Result := FModel
  else
    Result := nil;
end;

function TD3FakeFxRenderModels.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := FNextHandle;
  Inc(FNextHandle);
  AddCall(FxAdd, Result, AParms);
end;

procedure TD3FakeFxRenderModels.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  AddCall(FxUpdate, AHandle, AParms);
end;

procedure TD3FakeFxRenderModels.FreeEntityDef(const AHandle: Integer);
begin
  AddCall(FxFree, AHandle, Default(TD3RenderEntityParms));
end;

function TD3FakeFxRenderModels.Count(const AKind: TCallKind): Integer;
var
  LCall: TCall;
begin
  Result := 0;
  for LCall in FCalls do
    if LCall.Kind = AKind then
      Inc(Result);
end;

end.
