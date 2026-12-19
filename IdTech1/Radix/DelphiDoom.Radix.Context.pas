{******************************************************************************}
{                                                                              }
{  DelphiDoom: radix library - the state of a translation                      }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  What the fields of TRadixToWADConverter held between the steps              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Radix.Context;

interface

uses
  System.SysUtils, System.Generics.Collections,
  DelphiDoom.GameData.Intf, DelphiDoom.Radix.Types, DelphiDoom.Radix.Intf;

type
  /// <summary>
  ///   What the steps of the translation share: the container to read, the WAD to fill, the
  ///   palette that the first step finds and the lists that the later steps use (the aliases of
  ///   the PK3 entry, the names and sizes of the textures, the walls that are flats too)
  /// </summary>
  TRadixTranslationContext = class
  strict private
    FContainer: IRadixContainer;
    FWad: IGameWadComposer;
    FPatches: IGamePatchBuilder;
    FPalette: TBytes;
    FPaletteColors: TArray<Cardinal>;
    FAliases: TList<string>;
    FTextureNames: TList<string>;
    FPakEntries: TList<TRadixPakEntry>;
    FMarkFlats: TArray<Boolean>;
    FTextureWidths: TArray<Integer>;
    FTextureHeights: TArray<Integer>;
  public
    /// <summary>
    /// Binds the container, the WAD to fill and the patch builder; raises EArgumentNilException when any of them is nil
    /// </summary>
    constructor Create(const AContainer: IRadixContainer; const AWad: IGameWadComposer;
      const APatches: IGamePatchBuilder);
    destructor Destroy; override;
    /// <summary>The 768 bytes of the base palette, already scaled to 0..255; empty before the palette step</summary>
    procedure SetPalette(const APalette: TBytes);
    /// <summary>"RDXW0001=name" lines: the PK3 entry that says which lump is which picture</summary>
    procedure AddAlias(const ALump, AName: string);
    /// <summary>Sizes the MarkFlats, TextureWidths and TextureHeights arrays to one slot per texture</summary>
    procedure SetTextureSlots(ACount: Integer);
    /// <summary>The RADIX.DAT container being translated</summary>
    property Container: IRadixContainer read FContainer;
    /// <summary>The in-memory WAD that the steps add lumps to</summary>
    property Wad: IGameWadComposer read FWad;
    /// <summary>Builds patches (picture lumps) from columns of pixels</summary>
    property Patches: IGamePatchBuilder read FPatches;
    /// <summary>The 768 byte base palette; empty until the palette step has run</summary>
    property Palette: TBytes read FPalette;
    /// <summary>The palette as $00RRGGBB, 256 colors</summary>
    property PaletteColors: TArray<Cardinal> read FPaletteColors;
    /// <summary>Lines "LUMP=name" collected for the PK3 alias entry</summary>
    property Aliases: TList<string> read FAliases;
    /// <summary>Names of the textures, in the order of TEXTURE0</summary>
    property TextureNames: TList<string> read FTextureNames;
    /// <summary>Pictures to add to the PAK file system</summary>
    property PakEntries: TList<TRadixPakEntry> read FPakEntries;
    /// <summary>Per texture, True when the wall is also written as a flat</summary>
    property MarkFlats: TArray<Boolean> read FMarkFlats write FMarkFlats;
    /// <summary>Width of every texture, filled by the texture step for the steps after it</summary>
    property TextureWidths: TArray<Integer> read FTextureWidths write FTextureWidths;
    /// <summary>Height of every texture, filled by the texture step for the steps after it</summary>
    property TextureHeights: TArray<Integer> read FTextureHeights write FTextureHeights;
  end;

  /// <summary>One step of the translation: it reads some lumps and adds some others to the WAD</summary>
  IRadixPart = interface
    /// <summary>
    /// Runs the step: reads lumps of the container in AContext and adds the lumps it makes to the WAD
    /// </summary>
    ['{5C83D1E7-0B42-4A96-8E3F-71A9D6C20B58}']
    procedure Build(const AContext: TRadixTranslationContext);
  end;

implementation

{ TRadixTranslationContext }

constructor TRadixTranslationContext.Create(const AContainer: IRadixContainer;
  const AWad: IGameWadComposer; const APatches: IGamePatchBuilder);
begin
  inherited Create;
  if not Assigned(AContainer) then
    raise EArgumentNilException.Create('AContainer');
  if not Assigned(AWad) then
    raise EArgumentNilException.Create('AWad');
  if not Assigned(APatches) then
    raise EArgumentNilException.Create('APatches');
  FContainer := AContainer;
  FWad := AWad;
  FPatches := APatches;
  FAliases := TList<string>.Create;
  FTextureNames := TList<string>.Create;
  FPakEntries := TList<TRadixPakEntry>.Create;
end;

destructor TRadixTranslationContext.Destroy;
begin
  FPakEntries.Free;
  FTextureNames.Free;
  FAliases.Free;
  inherited Destroy;
end;

procedure TRadixTranslationContext.SetPalette(const APalette: TBytes);
var
  LColor: Integer;
begin
  FPalette := Copy(APalette, 0, 768);
  SetLength(FPaletteColors, 256);
  for LColor := 0 to 255 do
    FPaletteColors[LColor] := (Cardinal(FPalette[LColor * 3]) shl 16) or
      (Cardinal(FPalette[LColor * 3 + 1]) shl 8) or Cardinal(FPalette[LColor * 3 + 2]);
end;

procedure TRadixTranslationContext.AddAlias(const ALump, AName: string);
begin
  FAliases.Add(ALump + '=' + AName);
end;

procedure TRadixTranslationContext.SetTextureSlots(ACount: Integer);
begin
  SetLength(FMarkFlats, ACount);
  SetLength(FTextureWidths, ACount);
  SetLength(FTextureHeights, ACount);
end;

end.
