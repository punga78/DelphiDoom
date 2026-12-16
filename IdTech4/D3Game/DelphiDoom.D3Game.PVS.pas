{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPVS                                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Pvs.h, Pvs.cpp (idPVS: Init, Shutdown,   }
{  GetConnectedAreas, GetPVSArea(s), SetupCurrentPVS, MergeCurrentPVS,         }
{  AllocCurrentPVS, FreeCurrentPVS, InCurrentPVS). The making of the sets is   }
{  in DelphiDoom.D3Game.PVS.Builder. Based on the Doom 3 GPL Source Code.      }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PVS;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf;

type
  /// <summary>
  ///   idPVS over a render world. <c>Init</c> makes the set of every area (<c>TD3PVSBuilder</c>) and prints the
  ///   figures of the original, except the milliseconds it took; the current sets are bit strings of areas, at most
  ///   <c>D3_MAX_CURRENT_PVS</c> held at a time (a leaked handle ends in an error, as in the original).
  ///   <para>The portal states are read at every <c>SetupCurrentPVS</c> (<c>GetConnectedAreas</c>): the links of the
  ///   areas (area led to and portal handle) are read once, at <c>Init</c>, as the state of a portal is read by its
  ///   handle.</para>
  /// </summary>
  TD3PVS = class(TInterfacedObject, ID3PVS)
  strict private
    type
      TAreaLink = record
        // exitPortal_t.areas[1]
        NextArea: Integer;
        Handle: Integer;
      end;
  strict private
    FWorld: ID3RenderWorld;
    FPrinter: ID3GamePrinter;
    FNumAreas: Integer;
    FNumPortals: Integer;
    FAreaVisBytes: Integer;
    FAreaPVS: TBytes;
    FLinks: TArray<TArray<TAreaLink>>;
    FConnectedAreas: TArray<Boolean>;
    FAreaQueue: TArray<Integer>;
    FCurrentPVS: array[0..D3_MAX_CURRENT_PVS - 1] of TBytes;
    FCurrentHandle: array[0..D3_MAX_CURRENT_PVS - 1] of TD3PVSHandle;
    procedure GetConnectedAreas(const ASourceArea: Integer);
    function AllocCurrentPVS(const AHash: Cardinal): TD3PVSHandle;
    procedure CheckHandle(const AHandle: TD3PVSHandle; const AFunction: string);
    function BitIsSet(const AHandle: TD3PVSHandle; const AArea: Integer): Boolean;
    procedure RemoveUnconnected(const AHandle: TD3PVSHandle);
    procedure Fail(const AText: string);
  public
    /// <summary>
    ///   The set of the areas of a render world; the printer gets the lines of <c>Init</c> and the errors, and may be
    ///   nil
    /// </summary>
    constructor Create(const AWorld: ID3RenderWorld; const APrinter: ID3GamePrinter);
    destructor Destroy; override;
    /// <summary>idPVS::Init</summary>
    procedure Init;
    /// <summary>idPVS::Shutdown</summary>
    procedure Shutdown;
    /// <summary>The sets are made</summary>
    function IsReady: Boolean;
    /// <summary>The number of areas</summary>
    function NumAreas: Integer;
    /// <summary>idPVS::GetPVSArea</summary>
    function GetPVSArea(const APoint: TIdVec3): Integer;
    /// <summary>idPVS::GetPVSAreas</summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
      const AMaxAreas: Integer): Integer;
    /// <summary>idPVS::SetupCurrentPVS( point )</summary>
    function SetupCurrentPVS(const ASource: TIdVec3; const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::SetupCurrentPVS( bounds )</summary>
    function SetupCurrentPVS(const AMins, AMaxs: TIdVec3;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::SetupCurrentPVS( sourceArea )</summary>
    function SetupCurrentPVS(const ASourceArea: Integer;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::SetupCurrentPVS( sourceAreas, numSourceAreas )</summary>
    function SetupCurrentPVS(const ASourceAreas: TArray<Integer>; const ACount: Integer;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::MergeCurrentPVS</summary>
    function MergeCurrentPVS(const APVS1, APVS2: TD3PVSHandle): TD3PVSHandle;
    /// <summary>idPVS::FreeCurrentPVS</summary>
    procedure FreeCurrentPVS(const AHandle: TD3PVSHandle);
    /// <summary>idPVS::InCurrentPVS( handle, target )</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATarget: TIdVec3): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, bounds )</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const AMins, AMaxs: TIdVec3): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, targetArea )</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetArea: Integer): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, targetAreas, numTargetAreas )</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetAreas: TArray<Integer>;
      const ACount: Integer): Boolean; overload;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Errors,
  DelphiDoom.D3Game.PVS.Builder;

const
  SNoFreePVS = 'idPVS::AllocCurrentPVS: no free PVS left';
  SInvalidHandle = 'idPVS::%s: invalid handle';
  SPassageBytes = '%5d bytes passage memory used to build PVS'#10;
  SPassageKilobytes = '%5d KB passage memory used to build PVS'#10;
  SAreas = '%5d areas'#10;
  SPortals = '%5d portals'#10;
  SAverage = '%5d areas visible on average'#10;
  SDataBytes = '%5d bytes PVS data'#10;
  SDataKilobytes = '%5d KB PVS data'#10;

constructor TD3PVS.Create(const AWorld: ID3RenderWorld; const APrinter: ID3GamePrinter);
var
  LIndex: Integer;
begin
  inherited Create;
  FWorld := AWorld;
  FPrinter := APrinter;
  for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    FCurrentHandle[LIndex] := TD3PVSHandle.None;
end;

destructor TD3PVS.Destroy;
begin
  Shutdown;
  inherited Destroy;
end;

procedure TD3PVS.Fail(const AText: string);
begin
  TD3GameErrors.RaiseError(FPrinter, AnsiString(AText));
end;

procedure TD3PVS.Shutdown;
var
  LIndex: Integer;
begin
  FConnectedAreas := nil;
  FAreaQueue := nil;
  FAreaPVS := nil;
  FLinks := nil;
  FNumAreas := 0;
  FNumPortals := 0;
  FAreaVisBytes := 0;
  for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    FCurrentPVS[LIndex] := nil;
end;

function TD3PVS.IsReady: Boolean;
begin
  Result := FNumAreas > 0;
end;

function TD3PVS.NumAreas: Integer;
begin
  Result := FNumAreas;
end;

procedure TD3PVS.Init;
var
  LBuilder: TD3PVSBuilder;
  LArea, LIndex, LCount: Integer;
  LExit: TD3ExitPortal;
begin
  Shutdown;
  FNumAreas := FWorld.Areas.NumAreas;
  if FNumAreas <= 0 then
  begin
    FNumAreas := 0;
    Exit;
  end;
  SetLength(FConnectedAreas, FNumAreas);
  SetLength(FAreaQueue, FNumAreas);

  // the portals of every area (the area it leads to and its handle), for the states read later
  SetLength(FLinks, FNumAreas);
  for LArea := 0 to FNumAreas - 1 do
  begin
    LCount := FWorld.Areas.NumPortalsInArea(LArea);
    SetLength(FLinks[LArea], LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      LExit := FWorld.Areas.GetPortal(LArea, LIndex);
      FLinks[LArea][LIndex].NextArea := LExit.Areas[1];
      FLinks[LArea][LIndex].Handle := LExit.PortalHandle;
    end;
  end;

  LBuilder := TD3PVSBuilder.Create(FWorld.Areas, FPrinter);
  try
    LBuilder.Build;
    FAreaVisBytes := LBuilder.AreaVisBytes;
    FAreaPVS := LBuilder.AreaPVS;
    FNumPortals := LBuilder.NumPortals;
    for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    begin
      FCurrentHandle[LIndex] := TD3PVSHandle.None;
      SetLength(FCurrentPVS[LIndex], FAreaVisBytes);
    end;
    if Assigned(FPrinter) then
    begin
      if LBuilder.PassageMemory < 1024 then
        FPrinter.Printf(AnsiString(Format(SPassageBytes, [LBuilder.PassageMemory])))
      else
        FPrinter.Printf(AnsiString(Format(SPassageKilobytes, [LBuilder.PassageMemory shr 10])));
      // the "msec to calculate PVS" line of the original is not printed: it would make the output change at every run
      FPrinter.Printf(AnsiString(Format(SAreas, [FNumAreas])));
      FPrinter.Printf(AnsiString(Format(SPortals, [FNumPortals])));
      FPrinter.Printf(AnsiString(Format(SAverage, [LBuilder.TotalVisibleAreas div FNumAreas])));
      if FNumAreas * FAreaVisBytes < 1024 then
        FPrinter.Printf(AnsiString(Format(SDataBytes, [FNumAreas * FAreaVisBytes])))
      else
        FPrinter.Printf(AnsiString(Format(SDataKilobytes, [(FNumAreas * FAreaVisBytes) shr 10])));
    end;
  finally
    LBuilder.Free;
  end;
end;

procedure TD3PVS.GetConnectedAreas(const ASourceArea: Integer);
var
  LCurArea, LNextArea, LQueueStart, LQueueEnd, LIndex: Integer;
  LLink: TAreaLink;
begin
  // assumes the areas are all false
  LQueueStart := -1;
  LQueueEnd := 0;
  FConnectedAreas[ASourceArea] := True;
  LCurArea := ASourceArea;
  while LQueueStart < LQueueEnd do
  begin
    for LIndex := 0 to High(FLinks[LCurArea]) do
    begin
      LLink := FLinks[LCurArea][LIndex];
      if (FWorld.Portals.GetPortalState(LLink.Handle) and D3_PS_BLOCK_VIEW) <> 0 then
        Continue;
      // areas[1] is always the area the portal leads to
      LNextArea := LLink.NextArea;
      // if already visited this area
      if FConnectedAreas[LNextArea] then
        Continue;
      // add area to queue
      FAreaQueue[LQueueEnd] := LNextArea;
      Inc(LQueueEnd);
      FConnectedAreas[LNextArea] := True;
    end;
    Inc(LQueueStart);
    if LQueueStart < LQueueEnd then
      LCurArea := FAreaQueue[LQueueStart];
  end;
end;

function TD3PVS.GetPVSArea(const APoint: TIdVec3): Integer;
begin
  Result := FWorld.Areas.PointInArea(TGeoVec3.Make(APoint.X, APoint.Y, APoint.Z));
end;

function TD3PVS.GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  Result := FWorld.Areas.BoundsInAreas(TGeoBounds.Make(TGeoVec3.Make(AMins.X, AMins.Y, AMins.Z),
    TGeoVec3.Make(AMaxs.X, AMaxs.Y, AMaxs.Z)), AAreas, AMaxAreas);
end;

function TD3PVS.AllocCurrentPVS(const AHash: Cardinal): TD3PVSHandle;
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    if FCurrentHandle[LIndex].I = -1 then
    begin
      FCurrentHandle[LIndex].I := LIndex;
      FCurrentHandle[LIndex].H := AHash;
      // a set with no areas has no bytes: keep the row the size of the others
      if Length(FCurrentPVS[LIndex]) <> FAreaVisBytes then
        SetLength(FCurrentPVS[LIndex], FAreaVisBytes);
      Exit(FCurrentHandle[LIndex]);
    end;
  Fail(SNoFreePVS);
  Result := TD3PVSHandle.None;
end;

procedure TD3PVS.RemoveUnconnected(const AHandle: TD3PVSHandle);
var
  LIndex: Integer;
begin
  // remove unconnected areas from the PVS
  for LIndex := 0 to FNumAreas - 1 do
    if not FConnectedAreas[LIndex] then
      FCurrentPVS[AHandle.I][LIndex shr 3] := FCurrentPVS[AHandle.I][LIndex shr 3] and not (1 shl (LIndex and 7));
end;

function TD3PVS.SetupCurrentPVS(const ASource: TIdVec3; const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := SetupCurrentPVS(GetPVSArea(ASource), AType);
end;

function TD3PVS.SetupCurrentPVS(const AMins, AMaxs: TIdVec3; const AType: TD3PVSType): TD3PVSHandle;
var
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  LAreas := nil;
  LCount := GetPVSAreas(AMins, AMaxs, LAreas, D3_MAX_BOUNDS_AREAS);
  Result := SetupCurrentPVS(LAreas, LCount, AType);
end;

function TD3PVS.SetupCurrentPVS(const ASourceArea: Integer; const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := AllocCurrentPVS(Cardinal(ASourceArea));
  if (ASourceArea < 0) or (ASourceArea >= FNumAreas) then
  begin
    if FAreaVisBytes > 0 then
      FillChar(FCurrentPVS[Result.I][0], FAreaVisBytes, 0);
    Exit;
  end;

  if AType <> D3_PVS_CONNECTED_AREAS then
    Move(FAreaPVS[ASourceArea * FAreaVisBytes], FCurrentPVS[Result.I][0], FAreaVisBytes)
  else
    FillChar(FCurrentPVS[Result.I][0], FAreaVisBytes, $FF);

  if AType = D3_PVS_ALL_PORTALS_OPEN then
    Exit;

  FillChar(FConnectedAreas[0], FNumAreas * SizeOf(Boolean), 0);
  GetConnectedAreas(ASourceArea);
  RemoveUnconnected(Result);
end;

function TD3PVS.SetupCurrentPVS(const ASourceAreas: TArray<Integer>; const ACount: Integer;
  const AType: TD3PVSType): TD3PVSHandle;
var
  LIndex, LByte: Integer;
  LHash: Cardinal;
begin
  LHash := 0;
  for LIndex := 0 to ACount - 1 do
    LHash := LHash xor Cardinal(ASourceAreas[LIndex]);
  Result := AllocCurrentPVS(LHash);

  if (ACount <= 0) or (ASourceAreas[0] < 0) or (ASourceAreas[0] >= FNumAreas) then
  begin
    if FAreaVisBytes > 0 then
      FillChar(FCurrentPVS[Result.I][0], FAreaVisBytes, 0);
    Exit;
  end;

  if AType <> D3_PVS_CONNECTED_AREAS then
  begin
    // merge PVS of all areas the source is in
    Move(FAreaPVS[ASourceAreas[0] * FAreaVisBytes], FCurrentPVS[Result.I][0], FAreaVisBytes);
    for LIndex := 1 to ACount - 1 do
      for LByte := 0 to FAreaVisBytes - 1 do
        FCurrentPVS[Result.I][LByte] := FCurrentPVS[Result.I][LByte] or
          FAreaPVS[ASourceAreas[LIndex] * FAreaVisBytes + LByte];
  end
  else
    FillChar(FCurrentPVS[Result.I][0], FAreaVisBytes, $FF);

  if AType = D3_PVS_ALL_PORTALS_OPEN then
    Exit;

  FillChar(FConnectedAreas[0], FNumAreas * SizeOf(Boolean), 0);
  // get all areas connected to any of the source areas
  for LIndex := 0 to ACount - 1 do
    if not FConnectedAreas[ASourceAreas[LIndex]] then
      GetConnectedAreas(ASourceAreas[LIndex]);
  RemoveUnconnected(Result);
end;

procedure TD3PVS.CheckHandle(const AHandle: TD3PVSHandle; const AFunction: string);
begin
  if (AHandle.I < 0) or (AHandle.I >= D3_MAX_CURRENT_PVS) or (AHandle.H <> FCurrentHandle[AHandle.I].H) then
    Fail(Format(SInvalidHandle, [AFunction]));
end;

function TD3PVS.MergeCurrentPVS(const APVS1, APVS2: TD3PVSHandle): TD3PVSHandle;
var
  LIndex: Integer;
begin
  CheckHandle(APVS1, 'MergeCurrentPVS');
  CheckHandle(APVS2, 'MergeCurrentPVS');
  Result := AllocCurrentPVS(APVS1.H xor APVS2.H);
  for LIndex := 0 to FAreaVisBytes - 1 do
    FCurrentPVS[Result.I][LIndex] := FCurrentPVS[APVS1.I][LIndex] or FCurrentPVS[APVS2.I][LIndex];
end;

procedure TD3PVS.FreeCurrentPVS(const AHandle: TD3PVSHandle);
begin
  CheckHandle(AHandle, 'FreeCurrentPVS');
  FCurrentHandle[AHandle.I].I := -1;
end;

function TD3PVS.BitIsSet(const AHandle: TD3PVSHandle; const AArea: Integer): Boolean;
begin
  Result := (AArea >= 0) and ((AArea shr 3) < Length(FCurrentPVS[AHandle.I])) and
    ((FCurrentPVS[AHandle.I][AArea shr 3] and (1 shl (AArea and 7))) <> 0);
end;

function TD3PVS.InCurrentPVS(const AHandle: TD3PVSHandle; const ATarget: TIdVec3): Boolean;
var
  LTargetArea: Integer;
begin
  CheckHandle(AHandle, 'InCurrentPVS');
  LTargetArea := GetPVSArea(ATarget);
  if LTargetArea = -1 then
    Exit(False);
  Result := BitIsSet(AHandle, LTargetArea);
end;

function TD3PVS.InCurrentPVS(const AHandle: TD3PVSHandle; const AMins, AMaxs: TIdVec3): Boolean;
var
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  CheckHandle(AHandle, 'InCurrentPVS');
  LAreas := nil;
  LCount := GetPVSAreas(AMins, AMaxs, LAreas, D3_MAX_BOUNDS_AREAS);
  Result := InCurrentPVS(AHandle, LAreas, LCount);
end;

function TD3PVS.InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetArea: Integer): Boolean;
begin
  CheckHandle(AHandle, 'InCurrentPVS');
  if (ATargetArea < 0) or (ATargetArea >= FNumAreas) then
    Exit(False);
  Result := BitIsSet(AHandle, ATargetArea);
end;

function TD3PVS.InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetAreas: TArray<Integer>;
  const ACount: Integer): Boolean;
var
  LIndex: Integer;
begin
  CheckHandle(AHandle, 'InCurrentPVS');
  for LIndex := 0 to ACount - 1 do
    if BitIsSet(AHandle, ATargetAreas[LIndex]) then
      Exit(True);
  Result := False;
end;

end.
