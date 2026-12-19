{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - a model of the manager                      }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_local.h   }
{  and Model.cpp (idRenderModelStatic: InitEmpty, InitFromFile, PurgeModel,    }
{  LoadModel). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media        }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Manager.Model;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Md5.Intf,
  DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.Manager.Intf;

type
  /// <summary>
  ///   A model that the manager keeps: the name, the data a loader gave and the flags of a
  ///   level load. A model made by hand (the default, beam and sprite models, the stand-in for an
  ///   unknown type) has no loader: it is not reloadable and a purge does not remove it.
  /// </summary>
  TRenderModel = class(TInterfacedObject, IRenderModel)
  strict private
    FName: AnsiString;
    FKind: TRenderModelKind;
    FLoader: IRenderModelLoader;
    FData: TRenderModelData;
    FFixed: IStaticModel;
    FDefaulted: Boolean;
    FLoaded: Boolean;
    FLevelLoadReferenced: Boolean;
  public
    /// <summary>A model made by hand: no loader; AStatic is its data (nil for beam and sprite)</summary>
    constructor CreateFixed(const AName: AnsiString; const AKind: TRenderModelKind; const AStatic: IStaticModel;
      const ADefaulted: Boolean);
    /// <summary>A model read from a file: it is loaded at once (InitFromFile)</summary>
    constructor Create(const AName: AnsiString; const ALoader: IRenderModelLoader);
    /// <summary>Returns the name given to the constructor.</summary>
    function GetName: AnsiString;
    /// <summary>The kind passed to CreateFixed, or the kind of the loader for a loaded model.</summary>
    function GetKind: TRenderModelKind;
    /// <summary>nil when purged; the loader's surfaces for a loaded model, the fixed model otherwise.</summary>
    function GetStatic: IStaticModel;
    /// <summary>The loader's md5 data; nil for a purged model or one without a loader.</summary>
    function GetMd5: IMd5Model;
    /// <summary>Defaulted flag of the last load, or the flag given to CreateFixed.</summary>
    function GetIsDefaultModel: Boolean;
    /// <summary>False only after PurgeModel; True from creation otherwise.</summary>
    function GetIsLoaded: Boolean;
    /// <summary>True exactly when the model was created with a loader.</summary>
    function GetIsReloadable: Boolean;
    /// <summary>Time stamp stored by the last load; 0 for a fixed model.</summary>
    function GetTimeStamp: Int64;
    /// <summary>Returns the flag stored by SetLevelLoadReferenced; False on a new model.</summary>
    function GetLevelLoadReferenced: Boolean;
    /// <summary>Stores the flag as given; no other state changes.</summary>
    procedure SetLevelLoadReferenced(const AValue: Boolean);
    /// <summary>
    /// Runs the loader again with the model name, replaces the data and marks the model loaded.
    /// Does nothing for a model without a loader.
    /// </summary>
    procedure LoadModel;
    /// <summary>
    /// Discards the loaded data and marks the model not loaded; the name and loader are kept so
    /// LoadModel can bring it back. Does nothing for a model without a loader.
    /// </summary>
    procedure PurgeModel;
  end;

implementation

{ TRenderModel }

constructor TRenderModel.CreateFixed(const AName: AnsiString; const AKind: TRenderModelKind;
  const AStatic: IStaticModel; const ADefaulted: Boolean);
begin
  inherited Create;
  FName := AName;
  FKind := AKind;
  FFixed := AStatic;
  FDefaulted := ADefaulted;
  FLoaded := True;
end;

constructor TRenderModel.Create(const AName: AnsiString; const ALoader: IRenderModelLoader);
begin
  inherited Create;
  FName := AName;
  FKind := ALoader.Kind;
  FLoader := ALoader;
  LoadModel;
end;

function TRenderModel.GetName: AnsiString;
begin
  Result := FName;
end;

function TRenderModel.GetKind: TRenderModelKind;
begin
  Result := FKind;
end;

function TRenderModel.GetStatic: IStaticModel;
begin
  if not FLoaded then
    Result := nil
  else if Assigned(FLoader) then
    Result := FData.Static
  else
    Result := FFixed;
end;

function TRenderModel.GetMd5: IMd5Model;
begin
  if FLoaded and Assigned(FLoader) then
    Result := FData.Md5
  else
    Result := nil;
end;

function TRenderModel.GetIsDefaultModel: Boolean;
begin
  if Assigned(FLoader) then
    Result := FData.Defaulted
  else
    Result := FDefaulted;
end;

function TRenderModel.GetIsLoaded: Boolean;
begin
  Result := FLoaded;
end;

function TRenderModel.GetIsReloadable: Boolean;
begin
  Result := Assigned(FLoader);
end;

function TRenderModel.GetTimeStamp: Int64;
begin
  if Assigned(FLoader) then
    Result := FData.TimeStamp
  else
    Result := 0;
end;

function TRenderModel.GetLevelLoadReferenced: Boolean;
begin
  Result := FLevelLoadReferenced;
end;

procedure TRenderModel.SetLevelLoadReferenced(const AValue: Boolean);
begin
  FLevelLoadReferenced := AValue;
end;

procedure TRenderModel.LoadModel;
begin
  if not Assigned(FLoader) then
    Exit;
  FData := FLoader.Load(FName);
  FLoaded := True;
end;

procedure TRenderModel.PurgeModel;
begin
  if not Assigned(FLoader) then
    Exit;
  FData := Default(TRenderModelData);
  FLoaded := False;
end;

end.
