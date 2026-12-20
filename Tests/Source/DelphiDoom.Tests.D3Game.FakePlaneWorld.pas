{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a world of planes for the    }
{  physics of the player                                                       }
{                                                                              }
{  The fake world of Tools\Verifica\255\harness_physplayer.cpp written in      }
{  Delphi: convex brushes of planes, an axis aligned box swept against them    }
{  as in Quake III (the planes moved by the box, a pull back of 0.125), one    }
{  rounding to a float for every operation. It is not idClip.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakePlaneWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.PlayerBody.Intf;

type
  /// <summary>A plane of a brush: outward normal, inside when <c>n.p &lt; d</c></summary>
  TFakePlane = record
    Normal: TIdVec3;
    Dist: Single;
  end;

  /// <summary>A convex brush with its contents and the material of all its planes</summary>
  // stile-ok: S05 i piani e i brush sono i dati del mondo finto
  TFakeBrush = record
    Contents: Integer;
    Material: TCollisionMaterial;
    Planes: TArray<TFakePlane>;
  end;

  /// <summary>The box of the player in a world of brushes (ID3PlayerBody)</summary>
  // stile-ok: S05 i piani e i brush sono i dati del mondo finto
  TFakePlaneWorld = class(TInterfacedObject, ID3PlayerBody)
  strict private
    FBrushes: TList<TFakeBrush>;
    FMaterials: TObjectList<TCollisionMaterial>;
    FBounds: TGeoBounds;
    FOrigin: TIdVec3;
    FAxis: TIdMat3;
    FContents: Integer;
    class function Dot(const ANormal, APoint: TIdVec3): Single; static;
    class function Offset(const APlane: TFakePlane; const ABounds: TGeoBounds): Single; static;
    class function ClipBrush(const ABrush: TFakeBrush; const AStart, AEnd: TIdVec3; const ABounds: TGeoBounds;
      out AFraction: Single; out APlane: Integer): Integer; static;
    class function EndPos(const AStart, AEnd: TIdVec3; const AFraction: Single): TIdVec3; static;
    class procedure FillContact(var AContact: TContactInfo; const ABrush: TFakeBrush; const APlane: Integer); static;
    function ContentsOf(const AOrigin: TIdVec3; const ABounds: TGeoBounds; const AContentMask: Integer): Integer;
  public
    /// <summary>An empty world; the box has no size until <c>SetBounds</c></summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds a brush; the material with the surface flags belongs to the world</summary>
    procedure AddBrush(const AContents, ASurfaceFlags: Integer; const APlanes: TArray<TFakePlane>);
    /// <summary>A brush of the 6 axial planes in the order +x -x +y -y +z -z</summary>
    procedure AddBox(const AContents, ASurfaceFlags: Integer; const AMins, AMaxs: TIdVec3);
    { ID3PlayerBody }
    /// <summary>The box swept against the brushes of the mask: the nearest hit, 0 in the first it starts in</summary>
    procedure Translation(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3; const AContentMask: Integer);
    /// <summary>The contents of the brushes the box is strictly inside of</summary>
    function Contents(const AOrigin: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>The contents of the brushes the point is strictly inside of</summary>
    function PointContents(const APoint: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>One contact for every brush the box hits moving <c>ADepth</c> along <c>ADirection</c></summary>
    function Contacts(const AContacts: TList<TContactInfo>; const AMaxContacts: Integer;
      const ADirection: TIdVec3; const ADepth: Single; const AContentMask: Integer): Integer;
    /// <summary>The bounds of the box</summary>
    function GetBounds: TGeoBounds;
    /// <summary>The box gets these bounds</summary>
    procedure SetBounds(const ABounds: TGeoBounds);
    /// <summary>The contents of the box (only kept)</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the box</summary>
    function GetContents: Integer;
    /// <summary>The origin of the box</summary>
    function GetOrigin: TIdVec3;
    /// <summary>The axis of the box (the sweeps ignore it)</summary>
    function GetAxis: TIdMat3;
    /// <summary>Moves the box</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>Moves the box</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>Nothing</summary>
    procedure Unlink;
    /// <summary>False: the world has no end</summary>
    function IsOutsideWorld: Boolean;
    /// <summary>The contents of the box in the world (the fake has no other clip models)</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>Nil: the box is not on idClip</summary>
    function GetClipModel: TD3ClipModel;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Types;

const
  FAKE_EPSILON: Single = 0.125;

constructor TFakePlaneWorld.Create;
begin
  inherited Create;
  FBrushes := TList<TFakeBrush>.Create;
  FMaterials := TObjectList<TCollisionMaterial>.Create(True);
  FAxis := TIdMat3.Identity;
  FOrigin.Zero;
  FBounds := Default(TGeoBounds);
end;

destructor TFakePlaneWorld.Destroy;
begin
  FBrushes.Free;
  FMaterials.Free;
  inherited Destroy;
end;

procedure TFakePlaneWorld.AddBrush(const AContents, ASurfaceFlags: Integer; const APlanes: TArray<TFakePlane>);
var
  LBrush: TFakeBrush;
begin
  LBrush.Contents := AContents;
  LBrush.Material := TCollisionMaterial.Create('fake', AContents, False, False, ASurfaceFlags);
  FMaterials.Add(LBrush.Material);
  LBrush.Planes := APlanes;
  FBrushes.Add(LBrush);
end;

procedure TFakePlaneWorld.AddBox(const AContents, ASurfaceFlags: Integer; const AMins, AMaxs: TIdVec3);
var
  LPlanes: TArray<TFakePlane>;
begin
  SetLength(LPlanes, 6);
  LPlanes[0].Normal := TIdVec3.Create(1, 0, 0);
  LPlanes[0].Dist := AMaxs.X;
  LPlanes[1].Normal := TIdVec3.Create(-1, 0, 0);
  LPlanes[1].Dist := -AMins.X;
  LPlanes[2].Normal := TIdVec3.Create(0, 1, 0);
  LPlanes[2].Dist := AMaxs.Y;
  LPlanes[3].Normal := TIdVec3.Create(0, -1, 0);
  LPlanes[3].Dist := -AMins.Y;
  LPlanes[4].Normal := TIdVec3.Create(0, 0, 1);
  LPlanes[4].Dist := AMaxs.Z;
  LPlanes[5].Normal := TIdVec3.Create(0, 0, -1);
  LPlanes[5].Dist := -AMins.Z;
  AddBrush(AContents, ASurfaceFlags, LPlanes);
end;

class function TFakePlaneWorld.Dot(const ANormal, APoint: TIdVec3): Single;
var
  LQ1, LQ2, LQ3, LSum: Single;
begin
  LQ1 := ANormal.X * APoint.X;
  LQ2 := ANormal.Y * APoint.Y;
  LQ3 := ANormal.Z * APoint.Z;
  LSum := LQ1 + LQ2;
  Result := LSum + LQ3;
end;

// the distance of the plane moved by the box: the corner of the box that goes deepest
class function TFakePlaneWorld.Offset(const APlane: TFakePlane; const ABounds: TGeoBounds): Single;
var
  LOx, LOy, LOz, LP1, LP2, LP3, LSum, LOffset: Single;
begin
  if APlane.Normal.X < 0 then
    LOx := ABounds.Maxs.X
  else
    LOx := ABounds.Mins.X;
  if APlane.Normal.Y < 0 then
    LOy := ABounds.Maxs.Y
  else
    LOy := ABounds.Mins.Y;
  if APlane.Normal.Z < 0 then
    LOz := ABounds.Maxs.Z
  else
    LOz := ABounds.Mins.Z;
  LP1 := APlane.Normal.X * LOx;
  LP2 := APlane.Normal.Y * LOy;
  LP3 := APlane.Normal.Z * LOz;
  LSum := LP1 + LP2;
  LOffset := LSum + LP3;
  Result := APlane.Dist - LOffset;
end;

// 0: no hit, 1: hit at AFraction with APlane, 2: starts inside
class function TFakePlaneWorld.ClipBrush(const ABrush: TFakeBrush; const AStart, AEnd: TIdVec3;
  const ABounds: TGeoBounds; out AFraction: Single; out APlane: Integer): Integer;
var
  LIndex: Integer;
  LEnterFraction, LLeaveFraction: Single;
  LStartOut: Boolean;
  LDist, LDotStart, LDotEnd, LD1, LD2, LDen, LNum, LFraction: Single;
begin
  AFraction := 1.0;
  APlane := -1;
  LEnterFraction := -1.0;
  LLeaveFraction := 1.0;
  LStartOut := False;
  for LIndex := 0 to High(ABrush.Planes) do
  begin
    LDist := Offset(ABrush.Planes[LIndex], ABounds);
    LDotStart := Dot(ABrush.Planes[LIndex].Normal, AStart);
    LDotEnd := Dot(ABrush.Planes[LIndex].Normal, AEnd);
    LD1 := LDotStart - LDist;
    LD2 := LDotEnd - LDist;
    if LD1 > 0 then
      LStartOut := True;
    if (LD1 > 0) and ((LD2 >= FAKE_EPSILON) or (LD2 >= LD1)) then
      Exit(0);
    if (LD1 <= 0) and (LD2 <= 0) then
      Continue;
    LDen := LD1 - LD2;
    if LD1 > LD2 then
    begin
      LNum := LD1 - FAKE_EPSILON;
      LFraction := LNum / LDen;
      if LFraction < 0 then
        LFraction := 0;
      if LFraction > LEnterFraction then
      begin
        LEnterFraction := LFraction;
        APlane := LIndex;
      end;
    end
    else
    begin
      LNum := LD1 + FAKE_EPSILON;
      LFraction := LNum / LDen;
      if LFraction > 1 then
        LFraction := 1;
      if LFraction < LLeaveFraction then
        LLeaveFraction := LFraction;
    end;
  end;
  if not LStartOut then
    Exit(2);
  if (LEnterFraction < LLeaveFraction) and (LEnterFraction > -1.0) then
  begin
    AFraction := LEnterFraction;
    Exit(1);
  end;
  Result := 0;
end;

class function TFakePlaneWorld.EndPos(const AStart, AEnd: TIdVec3; const AFraction: Single): TIdVec3;
var
  LIndex: Integer;
  LDelta, LMove, LEnd: Single;
begin
  for LIndex := 0 to 2 do
  begin
    LDelta := AEnd[LIndex] - AStart[LIndex];
    LMove := AFraction * LDelta;
    LEnd := AStart[LIndex] + LMove;
    Result[LIndex] := LEnd;
  end;
end;

class procedure TFakePlaneWorld.FillContact(var AContact: TContactInfo; const ABrush: TFakeBrush;
  const APlane: Integer);
begin
  AContact := Default(TContactInfo);
  AContact.ContactType := TContactType.ctTrmVertex;
  if APlane >= 0 then
  begin
    AContact.Normal := TD3ClipConvert.ToGeo(ABrush.Planes[APlane].Normal);
    AContact.Dist := ABrush.Planes[APlane].Dist;
  end;
  AContact.Contents := ABrush.Contents;
  AContact.Material := ABrush.Material;
  AContact.EntityNum := D3_ENTITYNUM_WORLD;
  AContact.Id := 0;
end;

procedure TFakePlaneWorld.Translation(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AContentMask: Integer);
var
  LBrush: TFakeBrush;
  LFraction: Single;
  LPlane, LResult: Integer;
  LEndPos: TIdVec3;
begin
  ATrace := Default(TCollisionTrace);
  ATrace.Fraction := 1.0;
  ATrace.C.EntityNum := D3_ENTITYNUM_NONE;
  for LBrush in FBrushes do
  begin
    if (LBrush.Contents and AContentMask) = 0 then
      Continue;
    LResult := ClipBrush(LBrush, AStart, AEnd, FBounds, LFraction, LPlane);
    if LResult = 2 then
    begin
      ATrace.Fraction := 0.0;
      FillContact(ATrace.C, LBrush, -1);
      Break;
    end;
    if (LResult = 1) and (LFraction < ATrace.Fraction) then
    begin
      ATrace.Fraction := LFraction;
      FillContact(ATrace.C, LBrush, LPlane);
    end;
  end;
  if ATrace.Fraction >= 1.0 then
    LEndPos := AEnd
  else
    LEndPos := EndPos(AStart, AEnd, ATrace.Fraction);
  ATrace.EndPos := TD3ClipConvert.ToGeo(LEndPos);
  ATrace.EndAxis := TD3ClipConvert.ToGeo(FAxis);
  ATrace.C.Point := ATrace.EndPos;
end;

function TFakePlaneWorld.ContentsOf(const AOrigin: TIdVec3; const ABounds: TGeoBounds;
  const AContentMask: Integer): Integer;
var
  LBrush: TFakeBrush;
  LIndex: Integer;
  LInside: Boolean;
  LDist, LDotStart, LDistance: Single;
begin
  Result := 0;
  for LBrush in FBrushes do
  begin
    if (LBrush.Contents and AContentMask) = 0 then
      Continue;
    LInside := True;
    for LIndex := 0 to High(LBrush.Planes) do
    begin
      LDist := Offset(LBrush.Planes[LIndex], ABounds);
      LDotStart := Dot(LBrush.Planes[LIndex].Normal, AOrigin);
      LDistance := LDotStart - LDist;
      if LDistance >= 0 then
      begin
        LInside := False;
        Break;
      end;
    end;
    if LInside then
      Result := Result or LBrush.Contents;
  end;
end;

function TFakePlaneWorld.Contents(const AOrigin: TIdVec3; const AContentMask: Integer): Integer;
begin
  Result := ContentsOf(AOrigin, FBounds, AContentMask);
end;

function TFakePlaneWorld.PointContents(const APoint: TIdVec3; const AContentMask: Integer): Integer;
begin
  Result := ContentsOf(APoint, Default(TGeoBounds), AContentMask);
end;

function TFakePlaneWorld.Contacts(const AContacts: TList<TContactInfo>; const AMaxContacts: Integer;
  const ADirection: TIdVec3; const ADepth: Single; const AContentMask: Integer): Integer;
var
  LEnd: TIdVec3;
  LIndex, LPlane: Integer;
  LMove, LCoordinate, LFraction: Single;
  LBrush: TFakeBrush;
  LContact: TContactInfo;
begin
  AContacts.Clear;
  for LIndex := 0 to 2 do
  begin
    LMove := ADepth * ADirection[LIndex];
    LCoordinate := FOrigin[LIndex] + LMove;
    LEnd[LIndex] := LCoordinate;
  end;
  for LBrush in FBrushes do
  begin
    if AContacts.Count >= AMaxContacts then
      Break;
    if (LBrush.Contents and AContentMask) = 0 then
      Continue;
    if ClipBrush(LBrush, FOrigin, LEnd, FBounds, LFraction, LPlane) <> 1 then
      Continue;
    FillContact(LContact, LBrush, LPlane);
    LContact.Point := TD3ClipConvert.ToGeo(EndPos(FOrigin, LEnd, LFraction));
    AContacts.Add(LContact);
  end;
  Result := AContacts.Count;
end;

function TFakePlaneWorld.GetBounds: TGeoBounds;
begin
  Result := FBounds;
end;

procedure TFakePlaneWorld.SetBounds(const ABounds: TGeoBounds);
begin
  FBounds := ABounds;
end;

procedure TFakePlaneWorld.SetContents(const AContents: Integer);
begin
  FContents := AContents;
end;

function TFakePlaneWorld.GetContents: Integer;
begin
  Result := FContents;
end;

function TFakePlaneWorld.GetOrigin: TIdVec3;
begin
  Result := FOrigin;
end;

function TFakePlaneWorld.GetAxis: TIdMat3;
begin
  Result := FAxis;
end;

procedure TFakePlaneWorld.SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FOrigin := AOrigin;
  FAxis := AAxis;
end;

procedure TFakePlaneWorld.Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FOrigin := AOrigin;
  FAxis := AAxis;
end;

procedure TFakePlaneWorld.Unlink;
begin
end;

function TFakePlaneWorld.IsOutsideWorld: Boolean;
begin
  Result := False;
end;

function TFakePlaneWorld.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  if Assigned(AModel) then
    Result := 0
  else
    Result := Contents(FOrigin, -1);
end;

function TFakePlaneWorld.GetClipModel: TD3ClipModel;
begin
  Result := nil;
end;

end.
