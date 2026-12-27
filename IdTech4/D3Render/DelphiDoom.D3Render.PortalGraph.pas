{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the portals between the areas            }
{                                                                              }
{  Port of doublePortal_t, portalArea_t (the portals and the connected area    }
{  numbers) and of idRenderWorldLocal::ParseInterAreaPortals (the lists),      }
{  ClearPortalStates (RenderWorld_load.cpp), NumPortalsInArea, GetPortal       }
{  (RenderWorld.cpp), NumPortals, FindPortal, FloodConnectedAreas,             }
{  AreasAreConnected, SetPortalState, GetPortalState and                       }
{  BuildConnectedAreas (RenderWorld_portals.cpp) of the Doom 3 GPL Source      }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.PortalGraph;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Portal;

type
  /// <summary>
  ///   The portals of a map (doublePortal_t and the portal lists of portalArea_t) and the state that doors give
  ///   them: which areas are connected for the view, the location strings and the air.
  ///   <para>As in the original each area lists its portals in the reverse order of the file (every portal is put
  ///   at the head of the list): the flood of the view and <c>GetPortal</c> follow that order. The handle of a
  ///   portal is its index plus one; 0 means no portal. The graph owns the portals.</para>
  /// </summary>
  TD3PortalGraph = class
  strict private
    type
      TDoublePortal = record
        Portals: array[0..1] of TD3Portal;
        BlockingBits: Integer;
      end;
      TConnection = array[0..D3_NUM_PORTAL_ATTRIBUTES - 1] of Integer;
  strict private
    FNumAreas: Integer;
    FOwned: TObjectList<TD3Portal>;
    FAreaPortals: TArray<TList<TD3Portal>>;
    FDoublePortals: TArray<TDoublePortal>;
    FConnected: TArray<TConnection>;
    FConnectedAreaNum: Integer;
    procedure CheckArea(const AAreaNum: Integer; const AMessage: string);
    procedure CheckHandle(const AHandle: Integer; const AMessage: string);
    procedure FloodConnectedAreas(const AAreaNum, AAttribute: Integer);
    procedure FloodViewConnected(const AAreaNum: Integer; var AConnected: TArray<Boolean>);
  public
    /// <summary>
    ///   The portals of a map of <c>ANumAreas</c> areas, in the order of the file (SetupAreaRefs and
    ///   ParseInterAreaPortals); all open and flooded (ClearPortalStates). An area out of range is an error
    /// </summary>
    constructor Create(const ANumAreas: Integer; const APortals: array of TD3PortalSource);
    destructor Destroy; override;
    /// <summary>The number of areas</summary>
    property NumAreas: Integer read FNumAreas;
    /// <summary>The number of inter-area portals (NumPortals)</summary>
    function NumPortals: Integer;
    /// <summary>The portals of an area, the first is the last of the file; the list is the graph's (do not change it)</summary>
    function PortalsOfArea(const AAreaNum: Integer): TList<TD3Portal>;
    /// <summary>The blocking bits of a double portal by index (0 .. NumPortals-1)</summary>
    function BlockingBitsOf(const AIndex: Integer): Integer;
    /// <summary>A side of a double portal by index: 0 is in the list of the first area, 1 of the second</summary>
    function Side(const AIndex, ASide: Integer): TD3Portal;
    /// <summary>The number of portals of an area (NumPortalsInArea)</summary>
    function NumPortalsInArea(const AAreaNum: Integer): Integer;
    /// <summary>A portal of an area by its position in the list of the area (GetPortal)</summary>
    function GetPortal(const AAreaNum, APortalNum: Integer): TD3ExitPortal;
    /// <summary>
    ///   The handle of the first portal (in the order of the file) whose winding bounds touch the box, or 0
    ///   (FindPortal: the game uses it to find the portals inside doors)
    /// </summary>
    function FindPortal(const ABounds: TGeoBounds): Integer;
    /// <summary>
    ///   Sets the blocking bits (D3_PS_BLOCK_*) of a portal and floods again the connections that changed, from
    ///   the first area of the portal (SetPortalState). Handle 0 does nothing; out of range is an error
    /// </summary>
    procedure SetPortalState(const AHandle, ABlockTypes: Integer);
    /// <summary>The blocking bits of a portal; 0 for handle 0 (GetPortalState)</summary>
    function GetPortalState(const AHandle: Integer): Integer;
    /// <summary>
    ///   True when no portal with the blocking bit of <c>AConnection</c> (one of D3_PS_BLOCK_VIEW, _LOCATION,
    ///   _AIR) separates the areas (AreasAreConnected); false when either is -1
    /// </summary>
    function AreasAreConnected(const AAreaNum1, AAreaNum2, AConnection: Integer): Boolean;
    /// <summary>All the portals open and every connection flooded again (ClearPortalStates)</summary>
    procedure ClearPortalStates;
    /// <summary>
    ///   The areas reached from <c>AAreaNum</c> through the portals that do not block the view
    ///   (BuildConnectedAreas); every area with -1 (outside the world)
    /// </summary>
    function BuildConnectedAreas(const AAreaNum: Integer): TArray<Boolean>;
  end;

implementation

uses
  System.SysUtils;

const
  SPortalAreaOutOfRange = 'R_ParseInterAreaPortals: portal %d between areas %d and %d of %d';
  SBadAreaNumPortals = 'idRenderWorld::NumPortalsInArea: bad areanum %d';
  SBadAreaGetPortal = 'idRenderWorld::GetPortal: areaNum > numAreas (%d of %d)';
  SBadPortalNum = 'idRenderWorld::GetPortal: portalNum > numPortals (%d)';
  SBadSetPortal = 'SetPortalState: bad portal number %d';
  SBadGetPortal = 'GetPortalState: bad portal number %d';
  SBadConnectedAreas = 'idRenderWorldLocal::AreAreasConnected: bad parms: %d, %d';
  SBadConnection = 'idRenderWorldLocal::AreasAreConnected: bad connection number: %d';

{ TD3PortalGraph }

constructor TD3PortalGraph.Create(const ANumAreas: Integer; const APortals: array of TD3PortalSource);
var
  LIndex, LPoint, LCount: Integer;
  LReversed: TArray<TIdVec3>;
  LPortal: TD3Portal;
begin
  inherited Create;
  FNumAreas := ANumAreas;
  FOwned := TObjectList<TD3Portal>.Create(True);
  SetLength(FAreaPortals, FNumAreas);
  for LIndex := 0 to FNumAreas - 1 do
    FAreaPortals[LIndex] := TList<TD3Portal>.Create;
  SetLength(FConnected, FNumAreas);
  SetLength(FDoublePortals, Length(APortals));
  for LIndex := 0 to High(APortals) do
  begin
    if (APortals[LIndex].Area1 < 0) or (APortals[LIndex].Area1 >= FNumAreas) or
      (APortals[LIndex].Area2 < 0) or (APortals[LIndex].Area2 >= FNumAreas) then
      raise ED3RenderException.CreateFmt(SPortalAreaOutOfRange,
        [LIndex, APortals[LIndex].Area1, APortals[LIndex].Area2, FNumAreas]);

    // add the portal to a1
    LPortal := TD3Portal.Create(APortals[LIndex].Area2, LIndex, APortals[LIndex].Points);
    FOwned.Add(LPortal);
    FAreaPortals[APortals[LIndex].Area1].Insert(0, LPortal);
    FDoublePortals[LIndex].Portals[0] := LPortal;

    // reverse it for a2
    LCount := Length(APortals[LIndex].Points);
    SetLength(LReversed, LCount);
    for LPoint := 0 to LCount - 1 do
      LReversed[LPoint] := APortals[LIndex].Points[LCount - 1 - LPoint];
    LPortal := TD3Portal.Create(APortals[LIndex].Area1, LIndex, LReversed);
    FOwned.Add(LPortal);
    FAreaPortals[APortals[LIndex].Area2].Insert(0, LPortal);
    FDoublePortals[LIndex].Portals[1] := LPortal;
  end;
  ClearPortalStates;
end;

destructor TD3PortalGraph.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FAreaPortals) do
    FAreaPortals[LIndex].Free;
  FOwned.Free;
  inherited Destroy;
end;

procedure TD3PortalGraph.CheckArea(const AAreaNum: Integer; const AMessage: string);
begin
  if (AAreaNum < 0) or (AAreaNum >= FNumAreas) then
    raise ED3RenderException.CreateFmt(AMessage, [AAreaNum, FNumAreas]);
end;

procedure TD3PortalGraph.CheckHandle(const AHandle: Integer; const AMessage: string);
begin
  if (AHandle < 1) or (AHandle > Length(FDoublePortals)) then
    raise ED3RenderException.CreateFmt(AMessage, [AHandle]);
end;

function TD3PortalGraph.NumPortals: Integer;
begin
  Result := Length(FDoublePortals);
end;

function TD3PortalGraph.PortalsOfArea(const AAreaNum: Integer): TList<TD3Portal>;
begin
  Result := FAreaPortals[AAreaNum];
end;

function TD3PortalGraph.BlockingBitsOf(const AIndex: Integer): Integer;
begin
  Result := FDoublePortals[AIndex].BlockingBits;
end;

function TD3PortalGraph.Side(const AIndex, ASide: Integer): TD3Portal;
begin
  Result := FDoublePortals[AIndex].Portals[ASide];
end;

function TD3PortalGraph.NumPortalsInArea(const AAreaNum: Integer): Integer;
begin
  CheckArea(AAreaNum, SBadAreaNumPortals);
  Result := FAreaPortals[AAreaNum].Count;
end;

function TD3PortalGraph.GetPortal(const AAreaNum, APortalNum: Integer): TD3ExitPortal;
var
  LPortal: TD3Portal;
  LPoint: Integer;
begin
  // the original only checks areaNum > numAreas and reads out of its array for the others
  CheckArea(AAreaNum, SBadAreaGetPortal);
  if (APortalNum < 0) or (APortalNum >= FAreaPortals[AAreaNum].Count) then
    raise ED3RenderException.CreateFmt(SBadPortalNum, [APortalNum]);
  LPortal := FAreaPortals[AAreaNum][APortalNum];
  Result.Areas[0] := AAreaNum;
  Result.Areas[1] := LPortal.IntoArea;
  SetLength(Result.Points, LPortal.Winding.NumPoints);
  for LPoint := 0 to LPortal.Winding.NumPoints - 1 do
    Result.Points[LPoint] := LPortal.Winding[LPoint];
  Result.BlockingBits := FDoublePortals[LPortal.DoublePortal].BlockingBits;
  Result.PortalHandle := LPortal.DoublePortal + 1;
end;

function TD3PortalGraph.FindPortal(const ABounds: TGeoBounds): Integer;
var
  LIndex, LPoint: Integer;
  LWindingBounds: TGeoBounds;
  LPortal: TD3Portal;
begin
  for LIndex := 0 to High(FDoublePortals) do
  begin
    LPortal := FDoublePortals[LIndex].Portals[0];
    LWindingBounds.Clear;
    for LPoint := 0 to LPortal.Winding.NumPoints - 1 do
      LWindingBounds.AddPoint(LPortal.Winding[LPoint]);
    if LWindingBounds.IntersectsBounds(ABounds) then
      Exit(LIndex + 1);
  end;
  Result := 0;
end;

procedure TD3PortalGraph.FloodConnectedAreas(const AAreaNum, AAttribute: Integer);
var
  LPortal: TD3Portal;
begin
  if FConnected[AAreaNum][AAttribute] = FConnectedAreaNum then
    Exit;
  FConnected[AAreaNum][AAttribute] := FConnectedAreaNum;
  for LPortal in FAreaPortals[AAreaNum] do
    if FDoublePortals[LPortal.DoublePortal].BlockingBits and (1 shl AAttribute) = 0 then
      FloodConnectedAreas(LPortal.IntoArea, AAttribute);
end;

function TD3PortalGraph.AreasAreConnected(const AAreaNum1, AAreaNum2, AConnection: Integer): Boolean;
var
  LAttribute, LConnection: Integer;
begin
  if (AAreaNum1 = -1) or (AAreaNum2 = -1) then
    Exit(False);
  // the original accepts numAreas itself (> instead of >=) and reads after its array
  if (AAreaNum1 >= FNumAreas) or (AAreaNum2 >= FNumAreas) or (AAreaNum1 < 0) or (AAreaNum2 < 0) then
    raise ED3RenderException.CreateFmt(SBadConnectedAreas, [AAreaNum1, AAreaNum2]);
  LAttribute := 0;
  LConnection := AConnection;
  while LConnection > 1 do
  begin
    Inc(LAttribute);
    LConnection := LConnection shr 1;
  end;
  if (LAttribute >= D3_NUM_PORTAL_ATTRIBUTES) or ((1 shl LAttribute) <> AConnection) then
    raise ED3RenderException.CreateFmt(SBadConnection, [AConnection]);
  Result := FConnected[AAreaNum1][LAttribute] = FConnected[AAreaNum2][LAttribute];
end;

procedure TD3PortalGraph.SetPortalState(const AHandle, ABlockTypes: Integer);
var
  LOld, LAttribute: Integer;
begin
  if AHandle = 0 then
    Exit;
  CheckHandle(AHandle, SBadSetPortal);
  LOld := FDoublePortals[AHandle - 1].BlockingBits;
  if LOld = ABlockTypes then
    Exit;
  FDoublePortals[AHandle - 1].BlockingBits := ABlockTypes;

  // leave the connectedAreaGroup the same on one side, then flood fill from the other side with a new number for
  // each changed attribute
  for LAttribute := 0 to D3_NUM_PORTAL_ATTRIBUTES - 1 do
    if (LOld xor ABlockTypes) and (1 shl LAttribute) <> 0 then
    begin
      Inc(FConnectedAreaNum);
      FloodConnectedAreas(FDoublePortals[AHandle - 1].Portals[1].IntoArea, LAttribute);
    end;
end;

function TD3PortalGraph.GetPortalState(const AHandle: Integer): Integer;
begin
  if AHandle = 0 then
    Exit(0);
  CheckHandle(AHandle, SBadGetPortal);
  Result := FDoublePortals[AHandle - 1].BlockingBits;
end;

procedure TD3PortalGraph.ClearPortalStates;
var
  LIndex, LAttribute: Integer;
begin
  // all portals start off open
  for LIndex := 0 to High(FDoublePortals) do
    FDoublePortals[LIndex].BlockingBits := D3_PS_BLOCK_NONE;
  // flood fill all area connections
  for LIndex := 0 to FNumAreas - 1 do
    for LAttribute := 0 to D3_NUM_PORTAL_ATTRIBUTES - 1 do
    begin
      Inc(FConnectedAreaNum);
      FloodConnectedAreas(LIndex, LAttribute);
    end;
end;

procedure TD3PortalGraph.FloodViewConnected(const AAreaNum: Integer; var AConnected: TArray<Boolean>);
var
  LPortal: TD3Portal;
begin
  if AConnected[AAreaNum] then
    Exit;
  AConnected[AAreaNum] := True;
  // flood through all non-blocked portals
  for LPortal in FAreaPortals[AAreaNum] do
    if FDoublePortals[LPortal.DoublePortal].BlockingBits and D3_PS_BLOCK_VIEW = 0 then
      FloodViewConnected(LPortal.IntoArea, AConnected);
end;

function TD3PortalGraph.BuildConnectedAreas(const AAreaNum: Integer): TArray<Boolean>;
var
  LIndex: Integer;
begin
  SetLength(Result, FNumAreas);
  // if we are outside the world, we can see all areas
  if AAreaNum = -1 then
  begin
    for LIndex := 0 to FNumAreas - 1 do
      Result[LIndex] := True;
    Exit;
  end;
  // start with none visible, and flood fill from the current area
  FloodViewConnected(AAreaNum, Result);
end;

end.
