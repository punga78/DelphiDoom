{******************************************************************************}
{                                                                              }
{  DelphiDoom: the files of the external songs, from the directories and PAKs   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Music.ExternalSource;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Audio.Intf,
  DelphiDoom.Zone.Intf;

type
  /// <summary>
  ///   A song in the zone memory (PU_MUSIC): the zone writes nil in Data when it takes the
  ///   memory back, and the clip frees what is still there when it dies
  /// </summary>
  TEngineExternalMusicClip = class(TInterfacedObject, IExternalMusicClip)
  strict private
    FData: Pointer;
    FSize: Integer;
    FZone: IZoneAllocator;
  public
    /// <summary>
    ///   AContent is the song file and AZone the zone allocator: the bytes are copied into a zone block tagged
    ///   PU_MUSIC whose owner pointer is the clip own data field, so the zone can reclaim it. Raises
    ///   EArgumentNilException if AZone is nil.
    /// </summary>
    constructor Create(const AContent: TBytes; const AZone: IZoneAllocator);
    destructor Destroy; override;
    /// <summary>
    ///   Returns the pointer to the song bytes in the zone, or nil if the zone has already taken the block back.
    /// </summary>
    function GetData: Pointer;
    /// <summary>
    ///   Returns the size in bytes of the song as it was copied into the zone at creation.
    /// </summary>
    function GetSize: Integer;
    /// <summary>
    ///   Returns True while the zone block is still present; it becomes False when the zone purges the PU_MUSIC block
    ///   and writes nil in the data pointer, in which case the song must be loaded again.
    /// </summary>
    function GetIsLoaded: Boolean;
  end;

  /// <summary>Looks for the file as the engine does: preferred directories of the game, then the PAKs</summary>
  TEngineExternalMusicSource = class(TInterfacedObject, IExternalMusicSource)
  strict private
    FZone: IZoneAllocator;
  public
    /// <summary>
    ///   AZone is the zone allocator that will hold the songs loaded by TryLoad; it is kept for later. Raises
    ///   EArgumentNilException if it is nil.
    /// </summary>
    constructor Create(const AZone: IZoneAllocator);
    /// <summary>
    ///   Opens AFileName with a TPakStream in preferred mode (game directories first, then the PAK files), reads it
    ///   entirely and returns a clip holding the bytes in the zone. Returns nil when the file is not found.
    /// </summary>
    function TryLoad(const AFileName: string): IExternalMusicClip;
  end;

implementation

uses
  d_delphi,
  doomdef,
  w_pak,
  DelphiDoom.Zone.Types;

{ TEngineExternalMusicClip }

constructor TEngineExternalMusicClip.Create(const AContent: TBytes; const AZone: IZoneAllocator);
begin
  inherited Create;
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FZone := AZone;
  FSize := Length(AContent);
  FData := FZone.Allocate(FSize, ZONE_TAG_MUSIC, @FData);
  if FSize > 0 then
    Move(AContent[0], FData^, FSize);
end;

destructor TEngineExternalMusicClip.Destroy;
begin
  if Assigned(FData) then
    FZone.FreeBlock(FData);
  inherited Destroy;
end;

function TEngineExternalMusicClip.GetData: Pointer;
begin
  Result := FData;
end;

function TEngineExternalMusicClip.GetSize: Integer;
begin
  Result := FSize;
end;

function TEngineExternalMusicClip.GetIsLoaded: Boolean;
begin
  Result := Assigned(FData);
end;

{ TEngineExternalMusicSource }

constructor TEngineExternalMusicSource.Create(const AZone: IZoneAllocator);
begin
  inherited Create;
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FZone := AZone;
end;

function TEngineExternalMusicSource.TryLoad(const AFileName: string): IExternalMusicClip;
var
  LStream: TPakStream;
  LContent: TBytes;
begin
  Result := nil;
  LStream := TPakStream.Create(AFileName, pm_prefered, TGameDefState.gamedirectories);
  try
    if LStream.IOResult <> 0 then
      Exit;
    LStream.Seek(0, sFromBeginning);
    SetLength(LContent, LStream.Size);
    if Length(LContent) > 0 then
      LStream.Read(LContent[0], Length(LContent));
  finally
    LStream.Free;
  end;
  Result := TEngineExternalMusicClip.Create(LContent, FZone);
end;

end.
