{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the making of the PVS of the areas        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Pvs.cpp (idPVS::CreatePVSData,           }
{  FloodFrontPortalPVS_r, FrontPortalPVS, FloodPassagePVS_r, PassagePVS,       }
{  CreatePassages, CopyPortalPVSToMightSee, AreaPVSFromPortalPVS).             }
{  Based on the Doom 3 GPL Source Code.                                        }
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
unit DelphiDoom.D3Game.PVS.Builder;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.Winding, DelphiDoom.D3Render.Areas.Intf, DelphiDoom.D3Game.Intf;

type
  /// <summary>
  ///   The part of <c>idPVS::Init</c> that makes the set of every area from the portals of the render world: the
  ///   portals that can see each other by their planes (<c>FrontPortalPVS</c>), then by the passages between them
  ///   (<c>PassagePVS</c>), then the areas of the portals an area has. The portals are numbered by area, in the order
  ///   of <c>GetPortal</c>; a bit of a portal set is a portal.
  /// </summary>
  TD3PVSBuilder = class
  strict private
    type
      TPortal = record
        // the area the portal leads to
        AreaNum: Integer;
        // counter clockwise seen from the area the portal is part of
        Winding: TGeoWinding;
        Bounds: TGeoBounds;
        // the normal points towards the area the portal leads to
        Plane: TGeoPlane;
        // passages to the portals of the area this portal leads to; nil is empty
        Passages: TArray<TBytes>;
        Done: Boolean;
        Vis: TBytes;
        MightSee: TBytes;
      end;
      TArea = record
        FirstPortal: Integer;
        NumPortals: Integer;
        Bounds: TGeoBounds;
      end;
  strict private
    FAreas: ID3RenderAreas;
    FPrinter: ID3GamePrinter;
    FNumAreas: Integer;
    FNumPortals: Integer;
    FPortalVisBytes: Integer;
    FAreaVisBytes: Integer;
    FPortals: TArray<TPortal>;
    FPvsAreas: TArray<TArea>;
    FWindings: TObjectList<TGeoWinding>;
    FStack: TArray<TBytes>;
    FAreaPVS: TBytes;
    FPassageMemory: Integer;
    FTotalVisibleAreas: Integer;
    procedure CreatePVSData;
    procedure FloodFrontPortalPVS(const APortalIndex, AAreaNum: Integer);
    procedure FrontPortalPVS;
    procedure FloodPassagePVS(const ASource, APortal, ADepth: Integer);
    procedure PassagePVS;
    procedure CreatePassages;
    procedure CopyPortalPVSToMightSee;
    procedure AreaPVSFromPortalPVS;
    function StackBuffer(const ADepth: Integer): TBytes;
  public
    /// <summary>The builder of the areas of a render world; the printer (may be nil) gets the warnings</summary>
    constructor Create(const AAreas: ID3RenderAreas; const APrinter: ID3GamePrinter);
    destructor Destroy; override;
    /// <summary>
    ///   Makes the sets: <c>AreaPVS</c> holds <c>NumAreas</c> rows of <c>AreaVisBytes</c> bytes, the bit of an area
    ///   set in the rows of the areas that see it
    /// </summary>
    procedure Build;
    /// <summary>The number of areas</summary>
    property NumAreas: Integer read FNumAreas;
    /// <summary>The number of portals (GetPortalCount)</summary>
    property NumPortals: Integer read FNumPortals;
    /// <summary>The bytes of a row of <c>AreaPVS</c></summary>
    property AreaVisBytes: Integer read FAreaVisBytes;
    /// <summary>
    ///   The rows of the areas; all bits set when the map has no portals (a map of one room sees itself, and the
    ///   original does not clear the set then)
    /// </summary>
    property AreaPVS: TBytes read FAreaPVS;
    /// <summary>The bytes of the passages (the original prints them)</summary>
    property PassageMemory: Integer read FPassageMemory;
    /// <summary>The sum, over the areas that have portals, of the areas each sees</summary>
    property TotalVisibleAreas: Integer read FTotalVisibleAreas;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.PVS.Passages;

const
  MAX_PASSAGE_BOUNDS = 128;
  SMaxPassageBoundaries = 'max passage boundaries.';

constructor TD3PVSBuilder.Create(const AAreas: ID3RenderAreas; const APrinter: ID3GamePrinter);
begin
  inherited Create;
  FAreas := AAreas;
  FPrinter := APrinter;
  FWindings := TObjectList<TGeoWinding>.Create(True);
end;

destructor TD3PVSBuilder.Destroy;
begin
  FreeAndNil(FWindings);
  inherited Destroy;
end;

function TD3PVSBuilder.StackBuffer(const ADepth: Integer): TBytes;
begin
  if Length(FStack) <= ADepth then
    SetLength(FStack, ADepth + 1);
  if not Assigned(FStack[ADepth]) then
    SetLength(FStack[ADepth], FPortalVisBytes);
  Result := FStack[ADepth];
end;

procedure TD3PVSBuilder.Build;
var
  LArea: Integer;
begin
  FNumAreas := FAreas.NumAreas;
  FNumPortals := 0;
  FPassageMemory := 0;
  FTotalVisibleAreas := 0;
  if FNumAreas <= 0 then
    Exit;
  for LArea := 0 to FNumAreas - 1 do
    Inc(FNumPortals, FAreas.NumPortalsInArea(LArea));
  FAreaVisBytes := ((FNumAreas + 31) and not 31) shr 3;
  FPortalVisBytes := ((FNumPortals + 31) and not 31) shr 3;
  SetLength(FAreaPVS, FNumAreas * FAreaVisBytes);
  FillChar(FAreaPVS[0], Length(FAreaPVS), $FF);
  FPassageMemory := 0;
  FTotalVisibleAreas := 0;
  if FNumPortals = 0 then
    Exit;
  CreatePVSData;
  FrontPortalPVS;
  CopyPortalPVSToMightSee;
  PassagePVS;
  AreaPVSFromPortalPVS;
end;

procedure TD3PVSBuilder.CreatePVSData;
var
  LArea, LIndex, LCount, LPortalIndex: Integer;
  LExit: TD3ExitPortal;
  LWinding: TGeoWinding;
begin
  SetLength(FPortals, FNumPortals);
  SetLength(FPvsAreas, FNumAreas);
  LPortalIndex := 0;
  for LArea := 0 to FNumAreas - 1 do
  begin
    FPvsAreas[LArea].Bounds := TGeoBounds.Cleared;
    FPvsAreas[LArea].FirstPortal := LPortalIndex;
    FPvsAreas[LArea].NumPortals := 0;
    LCount := FAreas.NumPortalsInArea(LArea);
    for LIndex := 0 to LCount - 1 do
    begin
      LExit := FAreas.GetPortal(LArea, LIndex);
      // the winding goes counter clockwise seen from this area
      LWinding := TGeoWinding.Create(LExit.Points);
      FWindings.Add(LWinding);
      FPortals[LPortalIndex].Winding := LWinding;
      // areas[1] is always the area the portal leads to
      FPortals[LPortalIndex].AreaNum := LExit.Areas[1];
      SetLength(FPortals[LPortalIndex].Vis, FPortalVisBytes);
      SetLength(FPortals[LPortalIndex].MightSee, FPortalVisBytes);
      FPortals[LPortalIndex].Bounds := LWinding.GetBounds;
      LWinding.GetPlane(FPortals[LPortalIndex].Plane);
      // the plane normal points to the outside of the area
      FPortals[LPortalIndex].Plane := -FPortals[LPortalIndex].Plane;
      FPortals[LPortalIndex].Done := False;
      Inc(FPvsAreas[LArea].NumPortals);
      FPvsAreas[LArea].Bounds.AddBounds(FPortals[LPortalIndex].Bounds);
      Inc(LPortalIndex);
    end;
  end;
end;

procedure TD3PVSBuilder.FloodFrontPortalPVS(const APortalIndex, AAreaNum: Integer);
var
  LIndex, LN: Integer;
  LArea: TArea;
begin
  LArea := FPvsAreas[AAreaNum];
  for LIndex := 0 to LArea.NumPortals - 1 do
  begin
    LN := LArea.FirstPortal + LIndex;
    // don't flood through if this portal is not at the front
    if (FPortals[APortalIndex].MightSee[LN shr 3] and (1 shl (LN and 7))) = 0 then
      Continue;
    // don't flood through if already visited this portal
    if (FPortals[APortalIndex].Vis[LN shr 3] and (1 shl (LN and 7))) <> 0 then
      Continue;
    // this portal might be visible
    FPortals[APortalIndex].Vis[LN shr 3] := FPortals[APortalIndex].Vis[LN shr 3] or (1 shl (LN and 7));
    // flood through the portal
    FloodFrontPortalPVS(APortalIndex, FPortals[LN].AreaNum);
  end;
end;

procedure TD3PVSBuilder.FrontPortalPVS;
var
  LI, LJ, LK, LP, LN, LSide1, LSide2, LAreaSide: Integer;
  LP1, LP2: Integer;
  LArea: TArea;
  LBreak: Boolean;
begin
  for LI := 0 to FNumPortals - 1 do
  begin
    LP1 := LI;
    for LJ := 0 to FNumAreas - 1 do
    begin
      LArea := FPvsAreas[LJ];
      LSide1 := LArea.Bounds.PlaneSide(FPortals[LP1].Plane);
      LAreaSide := LSide1;
      // if the whole area is at the back side of the portal
      if LAreaSide = PLANESIDE_BACK then
        Continue;

      for LP := 0 to LArea.NumPortals - 1 do
      begin
        LP2 := LArea.FirstPortal + LP;

        // if the whole area is not at the front we need to check
        if LAreaSide <> PLANESIDE_FRONT then
        begin
          // if the second portal is completely at the back side of the first portal
          LSide1 := FPortals[LP2].Bounds.PlaneSide(FPortals[LP1].Plane);
          if LSide1 = PLANESIDE_BACK then
            Continue;
        end;

        // if the first portal is completely at the front of the second portal
        LSide2 := FPortals[LP1].Bounds.PlaneSide(FPortals[LP2].Plane);
        if LSide2 = PLANESIDE_FRONT then
          Continue;

        // if the second portal is not completely at the front of the first portal
        if LSide1 <> PLANESIDE_FRONT then
        begin
          // more accurate check: if more than an epsilon at the front side
          LBreak := False;
          for LK := 0 to FPortals[LP2].Winding.NumPoints - 1 do
            if FPortals[LP1].Plane.Side(FPortals[LP2].Winding[LK], ON_EPSILON) = PLANESIDE_FRONT then
            begin
              LBreak := True;
              Break;
            end;
          // second portal is at the back of the first portal
          if not LBreak then
            Continue;
        end;

        // if the first portal is not completely at the back side of the second portal
        if LSide2 <> PLANESIDE_BACK then
        begin
          // more accurate check: if more than an epsilon at the back side
          LBreak := False;
          for LK := 0 to FPortals[LP1].Winding.NumPoints - 1 do
            if FPortals[LP2].Plane.Side(FPortals[LP1].Winding[LK], ON_EPSILON) = PLANESIDE_BACK then
            begin
              LBreak := True;
              Break;
            end;
          // first portal is at the front of the second portal
          if not LBreak then
            Continue;
        end;

        // the portal might be visible at the front
        LN := LP2;
        FPortals[LP1].MightSee[LN shr 3] := FPortals[LP1].MightSee[LN shr 3] or (1 shl (LN and 7));
      end;
    end;
  end;

  // flood the front portal pvs for all portals
  for LI := 0 to FNumPortals - 1 do
    FloodFrontPortalPVS(LI, FPortals[LI].AreaNum);
end;

procedure TD3PVSBuilder.FloodPassagePVS(const ASource, APortal, ADepth: Integer);
var
  LIndex, LJ, LN: Integer;
  LArea: TArea;
  LPrevMightSee, LMightSee, LPassageVis, LPortalVis, LSourceVis: TBytes;
  LMore, LM: Byte;
begin
  LArea := FPvsAreas[FPortals[APortal].AreaNum];
  LPrevMightSee := StackBuffer(ADepth);
  LMightSee := StackBuffer(ADepth + 1);

  // check all portals for flooding into other areas
  for LIndex := 0 to LArea.NumPortals - 1 do
  begin
    LPassageVis := FPortals[APortal].Passages[LIndex];
    // if this passage is completely empty
    if not Assigned(LPassageVis) then
      Continue;

    LN := LArea.FirstPortal + LIndex;
    // if this portal cannot be seen through our current portal/passage stack
    if (LPrevMightSee[LN shr 3] and (1 shl (LN and 7))) = 0 then
      Continue;

    // mark the portal as visible
    FPortals[ASource].Vis[LN shr 3] := FPortals[ASource].Vis[LN shr 3] or (1 shl (LN and 7));
    LSourceVis := FPortals[ASource].Vis;

    LMore := 0;
    // use the portal PVS if it has been calculated
    if FPortals[LN].Done then
    begin
      LPortalVis := FPortals[LN].Vis;
      for LJ := 0 to FPortalVisBytes - 1 do
      begin
        // get new PVS which is decreased by going through this passage
        LM := LPrevMightSee[LJ] and LPassageVis[LJ] and LPortalVis[LJ];
        // check if anything might be visible through this passage that wasn't yet visible
        LMore := LMore or (LM and not LSourceVis[LJ]);
        // store new PVS
        LMightSee[LJ] := LM;
      end;
    end
    else
    begin
      // the p->mightSee is implicitly stored in the passageVis
      for LJ := 0 to FPortalVisBytes - 1 do
      begin
        LM := LPrevMightSee[LJ] and LPassageVis[LJ];
        LMore := LMore or (LM and not LSourceVis[LJ]);
        LMightSee[LJ] := LM;
      end;
    end;

    // if nothing more can be seen
    if LMore = 0 then
      Continue;

    // go through the portal
    FloodPassagePVS(ASource, LN, ADepth + 1);
  end;
end;

procedure TD3PVSBuilder.PassagePVS;
var
  LIndex, LPortal: Integer;
begin
  CreatePassages;
  FStack := nil;
  // calculate portal PVS by flooding through the passages
  for LIndex := 0 to FNumPortals - 1 do
  begin
    FillChar(FPortals[LIndex].Vis[0], FPortalVisBytes, 0);
    Move(FPortals[LIndex].MightSee[0], StackBuffer(0)[0], FPortalVisBytes);
    FloodPassagePVS(LIndex, LIndex, 0);
    FPortals[LIndex].Done := True;
  end;
  FStack := nil;
  // destroy the passages
  for LPortal := 0 to FNumPortals - 1 do
    FPortals[LPortal].Passages := nil;
end;

procedure TD3PVSBuilder.CreatePassages;
var
  LI, LJ, LL, LN, LNumBounds, LFront, LByteNum, LBitNum: Integer;
  LSides: array[0..MAX_PASSAGE_BOUNDS - 1] of Integer;
  LPassageBounds: TArray<TGeoPlane>;
  LArea: TArea;
  LSource, LTarget, LP: Integer;
  LWinding: TGeoWinding;
  LCanSee, LMightSee, LBit: Byte;
  LPassage: TBytes;
begin
  SetLength(LPassageBounds, MAX_PASSAGE_BOUNDS);
  for LI := 0 to FNumPortals - 1 do
  begin
    LSource := LI;
    LArea := FPvsAreas[FPortals[LSource].AreaNum];
    SetLength(FPortals[LSource].Passages, LArea.NumPortals);

    for LJ := 0 to LArea.NumPortals - 1 do
    begin
      LTarget := LArea.FirstPortal + LJ;
      LN := LTarget;

      // if the source portal cannot see this portal
      if (FPortals[LSource].MightSee[LN shr 3] and (1 shl (LN and 7))) = 0 then
      begin
        // not all portals in the area have to be visible because areas are not necessarily convex; also no passage
        // has to be created for the portal which is the opposite of the source
        FPortals[LSource].Passages[LJ] := nil;
        Continue;
      end;

      LPassage := nil;
      SetLength(LPassage, FPortalVisBytes);
      FPortals[LSource].Passages[LJ] := LPassage;
      Inc(FPassageMemory, FPortalVisBytes);

      // boundary plane normals point inwards
      LNumBounds := 0;
      if not TD3PVSPassageBoundaries.Add(FPortals[LSource].Winding, FPortals[LTarget].Winding, False,
        LPassageBounds, LNumBounds, MAX_PASSAGE_BOUNDS) and Assigned(FPrinter) then
        FPrinter.Warning(SMaxPassageBoundaries);
      if not TD3PVSPassageBoundaries.Add(FPortals[LTarget].Winding, FPortals[LSource].Winding, True,
        LPassageBounds, LNumBounds, MAX_PASSAGE_BOUNDS) and Assigned(FPrinter) then
        FPrinter.Warning(SMaxPassageBoundaries);

      // get all portals visible through this passage
      for LByteNum := 0 to FPortalVisBytes - 1 do
      begin
        LCanSee := 0;
        LMightSee := FPortals[LSource].MightSee[LByteNum] and FPortals[LTarget].MightSee[LByteNum];

        // go through eight portals at a time to speed things up
        for LBitNum := 0 to 7 do
        begin
          LBit := Byte(1 shl LBitNum);
          if (LMightSee and LBit) = 0 then
            Continue;

          LP := (LByteNum shl 3) + LBitNum;
          if FPortals[LP].AreaNum = FPortals[LSource].AreaNum then
            Continue;

          LFront := 0;
          LL := 0;
          while LL < LNumBounds do
          begin
            LSides[LL] := FPortals[LP].Bounds.PlaneSide(LPassageBounds[LL]);
            // if completely at the back of the passage bounding plane
            if LSides[LL] = PLANESIDE_BACK then
              Break;
            // if completely at the front
            if LSides[LL] = PLANESIDE_FRONT then
              Inc(LFront);
            Inc(LL);
          end;
          // if completely outside the passage
          if LL < LNumBounds then
            Continue;

          // if not at the front of all bounding planes and thus not completely inside the passage
          if LFront <> LNumBounds then
          begin
            LWinding := FPortals[LP].Winding.Copy;
            try
              LL := 0;
              while LL < LNumBounds do
              begin
                // only clip if the winding possibly crosses this plane
                if LSides[LL] = PLANESIDE_CROSS then
                begin
                  // clip away the part at the back of the bounding plane
                  LWinding.ClipInPlace(LPassageBounds[LL]);
                  // if completely clipped away
                  if LWinding.NumPoints = 0 then
                    Break;
                end;
                Inc(LL);
              end;
            finally
              LWinding.Free;
            end;
            // if completely outside the passage
            if LL < LNumBounds then
              Continue;
          end;

          LCanSee := LCanSee or LBit;
        end;

        // store results of all eight portals
        LPassage[LByteNum] := LCanSee;
      end;

      // can always see the target portal
      LPassage[LN shr 3] := LPassage[LN shr 3] or (1 shl (LN and 7));
    end;
  end;
end;

procedure TD3PVSBuilder.CopyPortalPVSToMightSee;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FNumPortals - 1 do
    Move(FPortals[LIndex].Vis[0], FPortals[LIndex].MightSee[0], FPortalVisBytes);
end;

procedure TD3PVSBuilder.AreaPVSFromPortalPVS;
var
  LI, LJ, LK, LAreaNum, LRow, LFirst: Integer;
  LArea: TArea;
begin
  FTotalVisibleAreas := 0;
  FillChar(FAreaPVS[0], FNumAreas * FAreaVisBytes, 0);

  for LI := 0 to FNumAreas - 1 do
  begin
    LArea := FPvsAreas[LI];
    LRow := LI * FAreaVisBytes;

    // the area is visible to itself
    FAreaPVS[LRow + (LI shr 3)] := FAreaPVS[LRow + (LI shr 3)] or (1 shl (LI and 7));

    if LArea.NumPortals = 0 then
      Continue;

    // store the PVS of all portals in this area at the first portal
    LFirst := LArea.FirstPortal;
    for LJ := 1 to LArea.NumPortals - 1 do
      for LK := 0 to FPortalVisBytes - 1 do
        FPortals[LFirst].Vis[LK] := FPortals[LFirst].Vis[LK] or FPortals[LFirst + LJ].Vis[LK];

    // the portals of this area are always visible
    for LJ := 0 to LArea.NumPortals - 1 do
    begin
      LK := LFirst + LJ;
      FPortals[LFirst].Vis[LK shr 3] := FPortals[LFirst].Vis[LK shr 3] or (1 shl (LK and 7));
    end;

    // set all areas to visible that can be seen from the portals of this area
    for LJ := 0 to FNumPortals - 1 do
      if (FPortals[LFirst].Vis[LJ shr 3] and (1 shl (LJ and 7))) <> 0 then
      begin
        LAreaNum := FPortals[LJ].AreaNum;
        FAreaPVS[LRow + (LAreaNum shr 3)] := FAreaPVS[LRow + (LAreaNum shr 3)] or (1 shl (LAreaNum and 7));
      end;

    // count the number of visible areas
    for LJ := 0 to FNumAreas - 1 do
      if (FAreaPVS[LRow + (LJ shr 3)] and (1 shl (LJ and 7))) <> 0 then
        Inc(FTotalVisibleAreas);
  end;
end;

end.
