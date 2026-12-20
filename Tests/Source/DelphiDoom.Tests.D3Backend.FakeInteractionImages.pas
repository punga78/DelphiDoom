{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the interactions    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeInteractionImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf;

type
  /// <summary>
  ///   ID3BackendInteractionImages for the tests: the images of the dictionary of the scenario by their names in
  ///   globalImages (_normalCubeMap, _ambient, _specularTable, _specular2DTable, _black, _flat), read at every call
  ///   (the same instance for the same name), nil for a name the scenario has not given
  /// </summary>
  TTestD3BackendInteractionImages = class(TInterfacedObject, ID3BackendInteractionImages)
  strict private
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    function Named(const AName: AnsiString): ID3BackendImage;
  public
    /// <summary>The dictionary is not owned</summary>
    constructor Create(const AImages: TDictionary<AnsiString, ID3BackendImage>);
    /// <summary>_normalCubeMap</summary>
    function NormalCubeMap: ID3BackendImage;
    /// <summary>_ambient</summary>
    function AmbientNormalMap: ID3BackendImage;
    /// <summary>_specularTable</summary>
    function SpecularTable: ID3BackendImage;
    /// <summary>_specular2DTable</summary>
    function Specular2DTable: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>_flat</summary>
    function FlatNormalMap: ID3BackendImage;
  end;

implementation

{ TTestD3BackendInteractionImages }

constructor TTestD3BackendInteractionImages.Create(const AImages: TDictionary<AnsiString, ID3BackendImage>);
begin
  inherited Create;
  FImages := AImages;
end;

function TTestD3BackendInteractionImages.Named(const AName: AnsiString): ID3BackendImage;
begin
  if not FImages.TryGetValue(AName, Result) then
    Result := nil;
end;

function TTestD3BackendInteractionImages.NormalCubeMap: ID3BackendImage;
begin
  Result := Named('_normalCubeMap');
end;

function TTestD3BackendInteractionImages.AmbientNormalMap: ID3BackendImage;
begin
  Result := Named('_ambient');
end;

function TTestD3BackendInteractionImages.SpecularTable: ID3BackendImage;
begin
  Result := Named('_specularTable');
end;

function TTestD3BackendInteractionImages.Specular2DTable: ID3BackendImage;
begin
  Result := Named('_specular2DTable');
end;

function TTestD3BackendInteractionImages.BlackImage: ID3BackendImage;
begin
  Result := Named('_black');
end;

function TTestD3BackendInteractionImages.FlatNormalMap: ID3BackendImage;
begin
  Result := Named('_flat');
end;

end.
