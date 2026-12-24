{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the vertex functions of PS_GAME                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  TVertex, GetVertexX, GetVertexY, IsValidVertex and GetVertexCount (the      }
{  PS_*Vertex* of psi_game.pas).                                               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.World.Vertices;

interface

uses
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionSection.Intf,
  DelphiDoom.ScriptHost.World.Intf;

type
  /// <summary>The vertex functions of the unit PS_GAME (called with the object as Self)</summary>
  TScriptVertices = class(TInterfacedObject, IScriptVertices, IScriptFunctionSection)
  strict private
    FWorld: IScriptWorld;
  public
    /// <summary>
    ///   Creates the vertex functions over the level of AWorld.
    /// </summary>
    /// <exception cref="EArgumentNilException">If the world is nil</exception>
    constructor Create(const AWorld: IScriptWorld);
    /// <summary>
    /// Registers the vertex functions in the script unit table.
    /// </summary>
    procedure Describe(const ATable: IScriptFunctionTable);
    /// <summary>
    /// Turns a vertex index into a script handle (index plus one), SCRIPT_INVALID_ID if the index is
    /// out of range.
    /// </summary>
    function TVertex(const AId: Integer): Integer;
    /// <summary>
    /// Gives X of a vertex through the world; 0 if the index is out of range.
    /// </summary>
    function GetVertexX(const AVertex: Integer): Integer;
    /// <summary>
    /// Gives Y of a vertex through the world; 0 if the index is out of range.
    /// </summary>
    function GetVertexY(const AVertex: Integer): Integer;
    /// <summary>
    /// Checks the index against the vertex count of the world.
    /// </summary>
    function IsValidVertex(const AVertex: Integer): Boolean;
    /// <summary>
    /// Gives the vertex count of the world.
    /// </summary>
    function GetVertexCount: Integer;
  end;

implementation

uses
  System.SysUtils;

{ TScriptVertices }

constructor TScriptVertices.Create(const AWorld: IScriptWorld);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FWorld := AWorld;
end;

procedure TScriptVertices.Describe(const ATable: IScriptFunctionTable);
begin
  ATable.AddMethodWithCustomResult('procedure TVertex(const id: Integer);', '!TVertex',
    'function TVertex(const id: Integer): !TVertex;', Self, @TScriptVertices.TVertex);
  ATable.AddMethod('function GetVertexX(const v: integer): fixed_t;', Self,
    @TScriptVertices.GetVertexX);
  ATable.AddMethod('function GetVertexY(const v: integer): fixed_t;', Self,
    @TScriptVertices.GetVertexY);
  ATable.AddMethod('function IsValidVertex(const v: Integer): boolean;', Self,
    @TScriptVertices.IsValidVertex);
  ATable.AddMethod('function GetVertexCount: Integer;', Self, @TScriptVertices.GetVertexCount);
end;

function TScriptVertices.TVertex(const AId: Integer): Integer;
begin
  if IsValidVertex(AId) then
    Result := AId + 1
  else
    Result := SCRIPT_INVALID_ID;
end;

function TScriptVertices.GetVertexX(const AVertex: Integer): Integer;
begin
  if IsValidVertex(AVertex) then
    Result := FWorld.VertexX(AVertex)
  else
    Result := 0;
end;

function TScriptVertices.GetVertexY(const AVertex: Integer): Integer;
begin
  if IsValidVertex(AVertex) then
    Result := FWorld.VertexY(AVertex)
  else
    Result := 0;
end;

function TScriptVertices.IsValidVertex(const AVertex: Integer): Boolean;
begin
  Result := (AVertex >= 0) and (AVertex < FWorld.VertexCount);
end;

function TScriptVertices.GetVertexCount: Integer;
begin
  Result := FWorld.VertexCount;
end;

end.
