{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - which sprite of which set a frame is,    }
{  for the HD pack (issue 217)                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdSpriteIndex;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.SurfaceSet,
  DelphiDoom.XcomSurface.HdImage, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>The surface set with a name, or nil (Mod::getSurfaceSet)</summary>
  TXcomHdSetSource = reference to function(const AName: string): TXcomSurfaceSet;

  /// <summary>The frame of the sprites of a terrain (the PCK of a MCD file), or nil</summary>
  TXcomHdTerrainSource = reference to function(const AName: string; AIndex: Integer): TXcomSurface;

  /// <summary>
  ///   The drawing blits frames, not names: this index goes from a frame (the object of the set, which does not
  ///   change during a battle) to the set and the index the pack knows it by, and asks the catalog for its picture.
  ///   It is built once from the sets the pack has: a name without an extension is a terrain first and then a set,
  ///   a name with one ('CURSOR.PCK') a set. Only the frames the pack has a file for are in it
  /// </summary>
  TXcomHdSpriteIndex = class
  strict private
    type
      TKey = record
        SetName: string;
        Index: Integer;
      end;
    var
      FCatalog: IXcomHdCatalog;
      FFrames: TDictionary<TXcomSurface, TKey>;
      FWarnings: TList<string>;
    procedure AddFrame(AFrame: TXcomSurface; const ASetName: string; AIndex: Integer);
    function TryAddTerrain(const AName: string; const ATerrains: TXcomHdTerrainSource;
      out AFailure: string): Boolean;
  public
    /// <summary>An empty index on a catalog (not nil)</summary>
    constructor Create(const ACatalog: IXcomHdCatalog);
    destructor Destroy; override;
    /// <summary>Finds the frames of every set of the pack; the frames found before are forgotten</summary>
    procedure Build(const ASets: TXcomHdSetSource; const ATerrains: TXcomHdTerrainSource);
    /// <summary>The picture of a frame at a scale, or nil when the pack has none (or the frame is not of a set)</summary>
    function Find(AFrame: TXcomSurface; AScale: Integer): TXcomHdImage;
    /// <summary>How many frames have a file in the pack</summary>
    function Count: Integer;
    /// <summary>The sets of the pack that are neither a set of the game nor a terrain, and similar notes</summary>
    function Warnings: TArray<string>;
  end;

implementation

const
  SUnknownSet = '%s: no set or terrain of the game has this name';
  SMissingFrame = '%s %d: the set has no such sprite';

constructor TXcomHdSpriteIndex.Create(const ACatalog: IXcomHdCatalog);
begin
  inherited Create;
  if not Assigned(ACatalog) then
    raise EArgumentNilException.Create('ACatalog');
  FCatalog := ACatalog;
  FFrames := TDictionary<TXcomSurface, TKey>.Create;
  FWarnings := TList<string>.Create;
end;

destructor TXcomHdSpriteIndex.Destroy;
begin
  FWarnings.Free;
  FFrames.Free;
  inherited Destroy;
end;

procedure TXcomHdSpriteIndex.AddFrame(AFrame: TXcomSurface; const ASetName: string; AIndex: Integer);
var
  LKey: TKey;
begin
  if not Assigned(AFrame) then
  begin
    FWarnings.Add(Format(SMissingFrame, [ASetName, AIndex]));
    Exit;
  end;
  LKey.SetName := ASetName;
  LKey.Index := AIndex;
  FFrames.AddOrSetValue(AFrame, LKey);
end;

function TXcomHdSpriteIndex.TryAddTerrain(const AName: string; const ATerrains: TXcomHdTerrainSource;
  out AFailure: string): Boolean;
var
  LIndex: Integer;
  LFrame: TXcomSurface;
begin
  AFailure := '';
  Result := False;
  if not Assigned(ATerrains) then
    Exit;
  for LIndex in FCatalog.Indexes(AName) do
  begin
    // a terrain the mod does not have says so with the exception of its files: the name is then of a set
    LFrame := nil;
    try
      LFrame := ATerrains(AName, LIndex);
    except
      on E: Exception do
      begin
        AFailure := E.ClassName + ': ' + E.Message;
        LFrame := nil;
      end;
    end;
    if AFailure <> '' then
      Exit(False);
    Result := True;
    AddFrame(LFrame, AName, LIndex);
  end;
end;

procedure TXcomHdSpriteIndex.Build(const ASets: TXcomHdSetSource; const ATerrains: TXcomHdTerrainSource);
var
  LName: string;
  LSet: TXcomSurfaceSet;
  LIndex: Integer;
  LFailure: string;
  LWarning: string;
begin
  FFrames.Clear;
  FWarnings.Clear;
  for LName in FCatalog.SetNames do
  begin
    // the terrains (the PCK of a MCD) have names without an extension, the sets of the game 'NAME.PCK'; a terrain
    // found as a set would be another copy of its frames, not the ones the map draws
    LFailure := '';
    if (Pos('.', LName) = 0) and TryAddTerrain(LName, ATerrains, LFailure) then
      Continue;
    LSet := nil;
    if Assigned(ASets) then
      LSet := ASets(LName);
    if not Assigned(LSet) then
    begin
      if LFailure <> '' then
        FWarnings.Add(Format(SUnknownSet, [LName]) + ' (' + LFailure + ')')
      else
        FWarnings.Add(Format(SUnknownSet, [LName]));
      Continue;
    end;
    for LIndex in FCatalog.Indexes(LName) do
      AddFrame(LSet.GetFrame(LIndex), LName, LIndex);
  end;
  // the catalog tells them on (to the log of the program)
  for LWarning in FWarnings do
    FCatalog.Warn(LWarning);
end;

function TXcomHdSpriteIndex.Find(AFrame: TXcomSurface; AScale: Integer): TXcomHdImage;
var
  LKey: TKey;
begin
  if not FFrames.TryGetValue(AFrame, LKey) then
    Exit(nil);
  Result := FCatalog.Find(LKey.SetName, LKey.Index, AFrame.Width, AFrame.Height, AScale);
end;

function TXcomHdSpriteIndex.Count: Integer;
begin
  Result := FFrames.Count;
end;

function TXcomHdSpriteIndex.Warnings: TArray<string>;
begin
  Result := FWarnings.ToArray;
end;

end.
