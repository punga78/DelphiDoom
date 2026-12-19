{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Video.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.EgaMemory.Intf;

type
  /// <summary>
  ///   The video manager of the EGA (id_vw.c and id_vw_ae.asm): the drawing routines of the game on the planar
  ///   memory. X of the block routines is in bytes (8 pixels), Y in pixels; the pixel routines have X and Y
  ///   in pixels. A block is drawn at BufferOfs only where the C says so (VW_MaskBlock and VW_MemToScreen are
  ///   given the destination offset)
  /// </summary>
  IKeenVideo = interface
    /// <summary>Returns the EGA memory.</summary>
    ['{5E3A8B21-D794-4F06-B2C8-71A0F4E5963D}']
    function GetMemory: IKeenEgaMemory;
    /// <summary>Returns the width of a video line in bytes.</summary>
    function GetLineWidth: Integer;
    /// <summary>Returns the offset of the buffer being drawn to.</summary>
    function GetBufferOfs: Integer;
    /// <summary>Sets the offset of the buffer being drawn to.</summary>
    procedure SetBufferOfs(AValue: Integer);
    /// <summary>Returns the offset of the displayed buffer.</summary>
    function GetDisplayOfs: Integer;
    /// <summary>Sets the offset of the displayed buffer.</summary>
    procedure SetDisplayOfs(AValue: Integer);
    /// <summary>Returns the horizontal pan.</summary>
    function GetPanX: Integer;
    /// <summary>Sets the horizontal pan.</summary>
    procedure SetPanX(AValue: Integer);
    /// <summary>Returns the vertical pan.</summary>
    function GetPanY: Integer;
    /// <summary>Sets the vertical pan.</summary>
    procedure SetPanY(AValue: Integer);
    /// <summary>Returns the horizontal pan in screen units.</summary>
    function GetPanSX: Integer;
    /// <summary>Sets the horizontal pan in screen units.</summary>
    procedure SetPanSX(AValue: Integer);
    /// <summary>Returns the vertical pan in screen units.</summary>
    function GetPanSY: Integer;
    /// <summary>Sets the vertical pan in screen units.</summary>
    procedure SetPanSY(AValue: Integer);
    /// <summary>Returns the pan adjustment.</summary>
    function GetPanAdjust: Integer;
    /// <summary>Sets the pan adjustment.</summary>
    procedure SetPanAdjust(AValue: Integer);
    /// <summary>Returns the CRTC start address.</summary>
    function GetCrtcStart: Integer;
    /// <summary>Returns the pel panning value.</summary>
    function GetPelPan: Integer;
    /// <summary>VW_SetLineWidth: bytes of a row of the virtual screen, and the table of the start of each row</summary>
    procedure SetLineWidth(AWidth: Integer);
    /// <summary>The offset of the row ARow from the start of a page (ylookup)</summary>
    function YLookup(ARow: Integer): Integer;
    /// <summary>VW_SetScreen: where the card starts to show the memory and the pel panning (0..7)</summary>
    procedure SetScreen(ACrtc, APelPan: Integer);
    /// <summary>Clears the video memory with the given color.</summary>
    procedure ClearVideo(AColor: Integer);
    /// <summary>Draws a single pixel with the given color.</summary>
    procedure Plot(AX, AY, AColor: Integer);
    /// <summary>Draws a horizontal line between the two X coordinates.</summary>
    procedure Hlin(AXLow, AXHigh, AY, AColor: Integer);
    /// <summary>Draws a vertical line between the two Y coordinates.</summary>
    procedure Vlin(AYLow, AYHigh, AX, AColor: Integer);
    /// <summary>Fills a rectangle with the given color.</summary>
    procedure Bar(AX, AY, AWidth, AHeight, AColor: Integer);
    /// <summary>VW_MaskBlock: the mask at AOffset of AData and then 4 planes, each APlaneSize bytes</summary>
    procedure MaskBlock(const AData: TBytes; AOffset, ADest, AWide, AHeight, APlaneSize: Integer);
    /// <summary>VW_MemToScreen: 4 planes of AWide * AHeight bytes</summary>
    procedure MemToScreen(const ASource: TBytes; ADest, AWide, AHeight: Integer);
    /// <summary>VW_ScreenToMem: the planes 0..3 of the block in a new array</summary>
    function ScreenToMem(ASource, AWide, AHeight: Integer): TBytes;
    /// <summary>VW_ScreenToScreen: a copy with the latches (the memory is the same: the blocks can overlap)</summary>
    procedure ScreenToScreen(ASource, ADest, AWide, AHeight: Integer);
    /// <summary>Draws an 8x8 tile.</summary>
    procedure DrawTile8(AX, AY, ATile: Integer);
    /// <summary>Draws a masked 8x8 tile.</summary>
    procedure DrawTile8Masked(AX, AY, ATile: Integer);
    /// <summary>Draws a 16x16 tile.</summary>
    procedure DrawTile16(AX, AY, ATile: Integer);
    /// <summary>Draws a masked 16x16 tile.</summary>
    procedure DrawTile16Masked(AX, AY, ATile: Integer);
    /// <summary>VW_DrawPic: AChunk is the number of the chunk (STARTPICS and more)</summary>
    procedure DrawPic(AX, AY, AChunk: Integer);
    /// <summary>VW_DrawMPic: AChunk is STARTPICM and more</summary>
    procedure DrawMaskedPic(AX, AY, AChunk: Integer);
    /// <summary>VW_DrawSprite: X and Y in pixels, the shift is the one of X; AChunk is STARTSPRITES and more</summary>
    procedure DrawSprite(AX, AY, AChunk: Integer);
    /// <summary>EGA memory.</summary>
    property Memory: IKeenEgaMemory read GetMemory;
    /// <summary>Width of a video line in bytes.</summary>
    property LineWidth: Integer read GetLineWidth;
    /// <summary>Offset of the buffer being drawn to.</summary>
    property BufferOfs: Integer read GetBufferOfs write SetBufferOfs;
    /// <summary>Offset of the displayed buffer.</summary>
    property DisplayOfs: Integer read GetDisplayOfs write SetDisplayOfs;
    /// <summary>Horizontal pan.</summary>
    property PanX: Integer read GetPanX write SetPanX;
    /// <summary>Vertical pan.</summary>
    property PanY: Integer read GetPanY write SetPanY;
    /// <summary>Horizontal pan in screen units.</summary>
    property PanSX: Integer read GetPanSX write SetPanSX;
    /// <summary>Vertical pan in screen units.</summary>
    property PanSY: Integer read GetPanSY write SetPanSY;
    /// <summary>Pan adjustment.</summary>
    property PanAdjust: Integer read GetPanAdjust write SetPanAdjust;
    /// <summary>The offset where the card starts to show the screen (the last VW_SetScreen)</summary>
    property CrtcStart: Integer read GetCrtcStart;
    /// <summary>Pel panning value.</summary>
    property PelPan: Integer read GetPelPan;
  end;

implementation

end.
