{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - an element of an SVG document (issue     }
{  217): name, attributes, children                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgElement;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections;

type
  /// <summary>
  ///   An element of the XML of an SVG: its name without the prefix of the namespace ('svg:path' is 'path'), its
  ///   attributes (the names keep their prefix: 'xlink:href') and its children, which it owns. The text between the
  ///   tags is not kept (the rasterizer draws no text)
  /// </summary>
  TXcomSvgElement = class
  strict private
    FName: string;
    FAttributes: TDictionary<string, string>;
    FChildren: TObjectList<TXcomSvgElement>;
  public
    /// <summary>An element without attributes and children</summary>
    constructor Create(const AName: string);
    destructor Destroy; override;
    /// <summary>Sets an attribute (the last one written wins)</summary>
    procedure SetAttribute(const AName, AValue: string);
    /// <summary>The value of an attribute; false when the element does not have it</summary>
    function TryGetAttribute(const AName: string; out AValue: string): Boolean;
    /// <summary>The value of an attribute, or ADefault</summary>
    function Attribute(const AName: string; const ADefault: string = ''): string;
    /// <summary>Adds a child; the element owns it from now on</summary>
    procedure AddChild(AChild: TXcomSvgElement);
    /// <summary>The name, without the prefix of the namespace</summary>
    property Name: string read FName;
    /// <summary>The children, in the order of the document</summary>
    property Children: TObjectList<TXcomSvgElement> read FChildren;
  end;

implementation

constructor TXcomSvgElement.Create(const AName: string);
var
  LColon: Integer;
begin
  inherited Create;
  LColon := Pos(':', AName);
  if LColon > 0 then
    FName := Copy(AName, LColon + 1, MaxInt)
  else
    FName := AName;
  FAttributes := TDictionary<string, string>.Create;
  FChildren := TObjectList<TXcomSvgElement>.Create(True);
end;

destructor TXcomSvgElement.Destroy;
begin
  FChildren.Free;
  FAttributes.Free;
  inherited Destroy;
end;

procedure TXcomSvgElement.SetAttribute(const AName, AValue: string);
begin
  FAttributes.AddOrSetValue(AName, AValue);
end;

function TXcomSvgElement.TryGetAttribute(const AName: string; out AValue: string): Boolean;
begin
  Result := FAttributes.TryGetValue(AName, AValue);
end;

function TXcomSvgElement.Attribute(const AName, ADefault: string): string;
begin
  if not FAttributes.TryGetValue(AName, Result) then
    Result := ADefault;
end;

procedure TXcomSvgElement.AddChild(AChild: TXcomSvgElement);
begin
  FChildren.Add(AChild);
end;

end.
