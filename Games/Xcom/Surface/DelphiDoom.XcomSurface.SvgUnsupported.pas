{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - what an SVG asks for that the rasterizer }
{  of the HD pack does not draw (issue 217): whoever draws a sprite is told,   }
{  instead of seeing a part of it missing                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgUnsupported;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.SvgElement;

type
  /// <summary>
  ///   The names of the elements and properties of a document that TXcomSvgRenderer ignores: text, images, use and
  ///   CSS in a style element; clips, masks, filters, markers and dashes; a radial gradient whose focus is not its
  ///   center
  /// </summary>
  TXcomSvgUnsupported = class
  strict private
    class procedure Add(AFound: TList<string>; const AName: string); static;
    class procedure CheckProperty(AFound: TList<string>; const AName, AValue: string); static;
    class procedure CheckElement(AFound: TList<string>; AElement: TXcomSvgElement); static;
  public
    /// <summary>What the document of ARoot asks for and is not drawn, each name once, in the order it is met</summary>
    class function Find(ARoot: TXcomSvgElement): TArray<string>; static;
  end;

implementation

const
  ELEMENTS: array[0..4] of string = ('text', 'image', 'use', 'style', 'foreignObject');
  PROPERTIES: array[0..6] of string = ('clip-path', 'mask', 'filter', 'stroke-dasharray', 'marker-start', 'marker-mid',
    'marker-end');
  RADIAL_GRADIENT = 'radialGradient';
  SFocus = 'fx/fy';

class procedure TXcomSvgUnsupported.Add(AFound: TList<string>; const AName: string);
begin
  if not AFound.Contains(AName) then
    AFound.Add(AName);
end;

class procedure TXcomSvgUnsupported.CheckProperty(AFound: TList<string>; const AName, AValue: string);
var
  LName: string;
begin
  // the editors write 'none' for what is not used
  if (Trim(AValue) = '') or SameText(Trim(AValue), 'none') then
    Exit;
  for LName in PROPERTIES do
    if SameText(AName, LName) then
      Add(AFound, LName);
end;

class procedure TXcomSvgUnsupported.CheckElement(AFound: TList<string>; AElement: TXcomSvgElement);
var
  LName: string;
  LValue: string;
  LDeclaration: string;
  LColon: Integer;
  LChild: TXcomSvgElement;
begin
  for LName in ELEMENTS do
    if SameText(AElement.Name, LName) then
      Add(AFound, LName);
  for LName in PROPERTIES do
    if AElement.TryGetAttribute(LName, LValue) then
      CheckProperty(AFound, LName, LValue);
  for LDeclaration in AElement.Attribute('style').Split([';']) do
  begin
    LColon := Pos(':', LDeclaration);
    if LColon > 0 then
      CheckProperty(AFound, Trim(Copy(LDeclaration, 1, LColon - 1)), Copy(LDeclaration, LColon + 1, MaxInt));
  end;
  // a focus equal to the center, as some editors write it, is what is drawn anyway
  if SameText(AElement.Name, RADIAL_GRADIENT)
    and ((AElement.TryGetAttribute('fx', LValue) and (LValue <> AElement.Attribute('cx')))
    or (AElement.TryGetAttribute('fy', LValue) and (LValue <> AElement.Attribute('cy')))) then
    Add(AFound, SFocus);
  for LChild in AElement.Children do
    CheckElement(AFound, LChild);
end;

class function TXcomSvgUnsupported.Find(ARoot: TXcomSvgElement): TArray<string>;
var
  LFound: TList<string>;
begin
  if not Assigned(ARoot) then
    raise EArgumentNilException.Create('ARoot');
  LFound := TList<string>.Create;
  try
    CheckElement(LFound, ARoot);
    Result := LFound.ToArray;
  finally
    LFound.Free;
  end;
end;

end.
