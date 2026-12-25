{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - an SVG file of the HD pack of sprites    }
{  drawn at the scale of the screen (issue 217)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgDecoder;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>
  ///   IXcomHdDecoder for SVG files: the drawing is made at the size of the sprite times the scale of the screen,
  ///   its viewBox filling it (without a viewBox the units are the pixels of the sprite). The catalog keeps the
  ///   picture, so a file is drawn again only when the scale changes. A file the rasterizer cannot read is refused
  ///   with the reason; one that is drawn but asks for something the rasterizer ignores (TXcomSvgUnsupported) gives
  ///   true with a note that says what
  /// </summary>
  TXcomSvgDecoder = class(TInterfacedObject, IXcomHdDecoder)
  public
    /// <summary>IXcomHdDecoder.Decode</summary>
    function Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
      out APixels: TArray<Cardinal>; out AReason: string): Boolean;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgTypes, DelphiDoom.XcomSurface.SvgFixed, DelphiDoom.XcomSurface.SvgElement,
  DelphiDoom.XcomSurface.SvgXmlReader, DelphiDoom.XcomSurface.SvgRenderer, DelphiDoom.XcomSurface.SvgUnsupported;

const
  SBadSprite = 'the sprite has no pixels';
  SNotDrawn = 'drawn without what the rasterizer does not know: %s';

function TXcomSvgDecoder.Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
  out APixels: TArray<Cardinal>; out AReason: string): Boolean;
var
  LRoot: TXcomSvgElement;
  LIgnored: TArray<string>;
begin
  APixels := nil;
  AReason := '';
  if (ASpriteWidth <= 0) or (ASpriteHeight <= 0) or (AScale <= 0) then
  begin
    AReason := SBadSprite;
    Exit(False);
  end;
  try
    LRoot := TXcomSvgXmlReader.Parse(AData);
    try
      APixels := TXcomSvgRenderer.Render(LRoot, ASpriteWidth * AScale, ASpriteHeight * AScale,
        TXcomSvgFixed.FromInt(ASpriteWidth), TXcomSvgFixed.FromInt(ASpriteHeight));
      LIgnored := TXcomSvgUnsupported.Find(LRoot);
      if Length(LIgnored) > 0 then
        AReason := Format(SNotDrawn, [string.Join(', ', LIgnored)]);
    finally
      LRoot.Free;
    end;
  except
    // the file is not one the rasterizer reads: a reason, not an error of the game
    on E: EXcomSvgException do
    begin
      AReason := E.Message;
      Exit(False);
    end;
  end;
  Result := True;
end;

end.
