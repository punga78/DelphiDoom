{******************************************************************************}
{                                                                              }
{  DelphiDoom: Xcom32 - the composition root Derived from OpenXcom (the        }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.Composition;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.Xcom.Intf, DelphiDoom.Xcom.ImageExporter;

type
  /// <summary>
  ///   The one place of Xcom32 that knows the classes behind the interfaces: the xcom formats library and the
  ///   libraries that it shares with the Doom engine (video palette, PNG, files). It does not touch ComposeEngine
  ///   nor TIdTechGeneration: OpenXcom is not an id Tech game
  /// </summary>
  TXcomComposition = class
  public
    /// <summary>The data of the game in the given folders</summary>
    class function OpenGameData(const AFolders: array of string): IXcomGameData; static;
    /// <summary>What saves an image as a PNG file</summary>
    class function CreateImageExporter: TXcomImageExporter; static;
    /// <summary>The reader of .RMP files, that also turns the records into the nodes of a block</summary>
    class function CreateRouteReader: IXcomRouteReader; static;
    /// <summary>The reader of .LBM files (the battlescape palettes of TFTD)</summary>
    class function CreateLbmReader: IXcomLbmReader; static;
  end;

implementation

uses
  DelphiDoom.Xcom.Factory, DelphiDoom.Xcom.PngEncoder, DelphiDoom.Png.Provider, DelphiDoom.Png.IndexedEncoder,
  DelphiDoom.Platform.Factory;

{ TXcomComposition }

class function TXcomComposition.OpenGameData(const AFolders: array of string): IXcomGameData;
begin
  Result := TXcomFactory.CreateGameData(TXcomFactory.CreateFolderFiles(AFolders));
end;

class function TXcomComposition.CreateImageExporter: TXcomImageExporter;
begin
  Result := TXcomImageExporter.Create(
    TXcomPngEncoder.Create(TPngIndexedEncoder.Create(TPngProvider.Client)),
    TPlatformFactory.CreateFileStore);
end;

class function TXcomComposition.CreateLbmReader: IXcomLbmReader;
begin
  Result := TXcomFactory.CreateLbmReader;
end;

class function TXcomComposition.CreateRouteReader: IXcomRouteReader;
begin
  Result := TXcomFactory.CreateRouteReader;
end;

end.
