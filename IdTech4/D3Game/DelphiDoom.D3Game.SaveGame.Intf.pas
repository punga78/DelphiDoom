{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the contract of the save games           }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SaveGame.h (idSaveGame,          }
{  idRestoreGame) and framework\BuildVersion.h (BUILD_NUMBER).                 }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SaveGame.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Vec5,
  DelphiDoom.MathCore.Float.Vec6, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Host.Input.Types;

const
  /// <summary>BUILD_NUMBER of framework\BuildVersion.h: what <c>WriteBuildNumber</c> writes</summary>
  D3_BUILD_NUMBER = 1304;
  /// <summary>INITIAL_RELEASE_BUILD_NUMBER: the build of the first saves a class may have to read</summary>
  D3_INITIAL_RELEASE_BUILD_NUMBER = 1262;

type
  ID3SaveGame = interface;
  ID3RestoreGame = interface;

  /// <summary>
  ///   idSaveGame: what a class writes of itself. The encodings are those of the original (little endian integers and
  ///   floats, a boolean as one byte, a string as its length and its bytes); an object is written as its index in the
  ///   list of the objects of the save.
  /// </summary>
  ID3SaveGame = interface
    ['{8E2B6C41-3F7A-4D95-B0C8-1A5E9D27F346}']
    /// <summary>idSaveGame::Write: the bytes of a buffer</summary>
    procedure Write(const ABuffer; const ALength: Integer);
    /// <summary>idSaveGame::WriteInt</summary>
    procedure WriteInt(const AValue: Integer);
    /// <summary>idSaveGame::WriteJoint: a joint handle as an integer</summary>
    procedure WriteJoint(const AValue: Integer);
    /// <summary>idSaveGame::WriteShort</summary>
    procedure WriteShort(const AValue: SmallInt);
    /// <summary>idSaveGame::WriteByte</summary>
    procedure WriteByte(const AValue: Byte);
    /// <summary>idSaveGame::WriteSignedChar</summary>
    procedure WriteSignedChar(const AValue: ShortInt);
    /// <summary>idSaveGame::WriteFloat</summary>
    procedure WriteFloat(const AValue: Single);
    /// <summary>idSaveGame::WriteBool: one byte, 1 or 0</summary>
    procedure WriteBool(const AValue: Boolean);
    /// <summary>idSaveGame::WriteString: the length, then the bytes without a terminator</summary>
    procedure WriteString(const AValue: AnsiString);
    /// <summary>idSaveGame::WriteVec2</summary>
    procedure WriteVec2(const AValue: TIdVec2);
    /// <summary>idSaveGame::WriteVec3</summary>
    procedure WriteVec3(const AValue: TIdVec3);
    /// <summary>idSaveGame::WriteVec4</summary>
    procedure WriteVec4(const AValue: TIdVec4);
    /// <summary>idSaveGame::WriteVec6</summary>
    procedure WriteVec6(const AValue: TIdVec6);
    /// <summary>idSaveGame::WriteWinding: the number of points, then x y z s t of each</summary>
    procedure WriteWinding(const APoints: TArray<TIdVec5>);
    /// <summary>idSaveGame::WriteBounds: the mins, then the maxs</summary>
    procedure WriteBounds(const AValue: TGeoBounds);
    /// <summary>idSaveGame::WriteMat3: the rows in order</summary>
    procedure WriteMat3(const AValue: TIdMat3);
    /// <summary>idSaveGame::WriteAngles: pitch, yaw, roll</summary>
    procedure WriteAngles(const AValue: TIdAngles);
    /// <summary>
    ///   idSaveGame::WriteObject: the index of the object in the list (0 for nil; 0 and a debug line for an object
    ///   that is not in the list)
    /// </summary>
    procedure WriteObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteStaticObject: the object saved in place (its classes from the first one down)</summary>
    procedure WriteStaticObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteDict: the number of pairs and the pairs in order; -1 for nil</summary>
    procedure WriteDict(const ADict: TIdDict);
    /// <summary>
    ///   idSaveGame::WriteMaterial and the writers of the other declarations by name (skin, particle, fx, sound shader,
    ///   model def, model): the name, empty for none
    /// </summary>
    procedure WriteMaterial(const AName: AnsiString);
    /// <summary>idSaveGame::WriteUsercmd</summary>
    procedure WriteUsercmd(const AValue: TD3Usercmd);
    /// <summary>idSaveGame::WriteContactInfo (the material by name)</summary>
    procedure WriteContactInfo(const AValue: TContactInfo);
    /// <summary>idSaveGame::WriteTrace</summary>
    procedure WriteTrace(const AValue: TCollisionTrace);
    /// <summary>idSaveGame::WriteTraceModel: every slot of the arrays, then 3 bytes of padding</summary>
    procedure WriteTraceModel(const AValue: TTraceModel);
    /// <summary>idSaveGame::WriteBuildNumber: writes D3_BUILD_NUMBER, the argument is not used (as in the original)</summary>
    procedure WriteBuildNumber(const AValue: Integer);
    /// <summary>idSaveGame::AddObject: an object of the save (an object added twice keeps its first index)</summary>
    procedure AddObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteObjectList: the number of the objects and their class names</summary>
    procedure WriteObjectList;
    /// <summary>
    ///   idSaveGame::Close: the shared state (sound commands, trace models), then every object of the list saved by
    ///   its classes; the list is emptied
    /// </summary>
    procedure Close;
  end;

  /// <summary>
  ///   idRestoreGame: what a class reads of itself, in the order it was written. A damaged save is an error of the game
  ///   (<c>ED3GameException</c>) that frees the objects made so far if <c>RestoreObjects</c> has not started; nothing
  ///   is read outside the stream.
  /// </summary>
  // stile-ok: S05 il contratto del salvataggio: le due facce di SaveGame.h e le due interfacce piccole che chiedono
  ID3RestoreGame = interface
    ['{4C91E7A2-6B05-4F38-9D1E-7A2C5B83E0D9}']
    /// <summary>
    ///   idRestoreGame::Error: frees the objects made by <c>CreateObjects</c> (not once <c>RestoreObjects</c> has
    ///   started: they refer to each other and belong to the caller, who frees them with <c>DeleteObjects</c>) and
    ///   raises the error of the game
    /// </summary>
    procedure Error(const AText: AnsiString);
    /// <summary>idRestoreGame::Read: fills a buffer</summary>
    procedure Read(var ABuffer; const ALength: Integer);
    /// <summary>idRestoreGame::ReadInt</summary>
    function ReadInt: Integer;
    /// <summary>idRestoreGame::ReadJoint</summary>
    function ReadJoint: Integer;
    /// <summary>idRestoreGame::ReadShort</summary>
    function ReadShort: SmallInt;
    /// <summary>idRestoreGame::ReadByte</summary>
    function ReadByte: Byte;
    /// <summary>idRestoreGame::ReadSignedChar</summary>
    function ReadSignedChar: ShortInt;
    /// <summary>idRestoreGame::ReadFloat</summary>
    function ReadFloat: Single;
    /// <summary>idRestoreGame::ReadBool: any byte other than 0 is true</summary>
    function ReadBool: Boolean;
    /// <summary>idRestoreGame::ReadString: a negative length is an error</summary>
    function ReadString: AnsiString;
    /// <summary>idRestoreGame::ReadVec2</summary>
    function ReadVec2: TIdVec2;
    /// <summary>idRestoreGame::ReadVec3</summary>
    function ReadVec3: TIdVec3;
    /// <summary>idRestoreGame::ReadVec4</summary>
    function ReadVec4: TIdVec4;
    /// <summary>idRestoreGame::ReadVec6</summary>
    function ReadVec6: TIdVec6;
    /// <summary>idRestoreGame::ReadWinding</summary>
    function ReadWinding: TArray<TIdVec5>;
    /// <summary>idRestoreGame::ReadBounds</summary>
    function ReadBounds: TGeoBounds;
    /// <summary>idRestoreGame::ReadMat3</summary>
    function ReadMat3: TIdMat3;
    /// <summary>idRestoreGame::ReadAngles</summary>
    function ReadAngles: TIdAngles;
    /// <summary>idRestoreGame::ReadObject: the object of the index (nil for 0); an index out of the list is an error</summary>
    function ReadObject: TObject;
    /// <summary>idRestoreGame::ReadStaticObject: the object restored in place</summary>
    procedure ReadStaticObject(const AObject: TObject);
    /// <summary>
    ///   idRestoreGame::ReadDict: the dictionary is cleared and filled; a saved -1 leaves it as it was (the original
    ///   only clears its own pointer)
    /// </summary>
    procedure ReadDict(const ADict: TIdDict);
    /// <summary>idRestoreGame::ReadMaterial and the other declarations: the name, empty for none</summary>
    function ReadMaterial: AnsiString;
    /// <summary>idRestoreGame::ReadUsercmd</summary>
    function ReadUsercmd: TD3Usercmd;
    /// <summary>idRestoreGame::ReadContactInfo: the material is looked up by name (nil without a finder)</summary>
    function ReadContactInfo: TContactInfo;
    /// <summary>idRestoreGame::ReadTrace</summary>
    function ReadTrace: TCollisionTrace;
    /// <summary>idRestoreGame::ReadTraceModel into a model of the caller</summary>
    procedure ReadTraceModel(const ATarget: TTraceModel);
    /// <summary>idRestoreGame::ReadBuildNumber</summary>
    procedure ReadBuildNumber;
    /// <summary>idRestoreGame::GetBuildNumber: the build of the save, for the classes that read older saves</summary>
    function GetBuildNumber: Integer;
    /// <summary>
    ///   idRestoreGame::CreateObjects: reads the list of the objects and makes an object of each class (an unknown
    ///   class is an error)
    /// </summary>
    procedure CreateObjects;
    /// <summary>
    ///   idRestoreGame::RestoreObjects: the shared state, then every object restored by its classes, then the entities
    ///   regenerated (<c>UpdateVisuals</c>, <c>Present</c>)
    /// </summary>
    procedure RestoreObjects;
    /// <summary>
    ///   idRestoreGame::DeleteObjects: frees the objects made by <c>CreateObjects</c> and empties the list (a second
    ///   call, or an error after it, frees nothing)
    /// </summary>
    procedure DeleteObjects;
    /// <summary>
    ///   In place of <c>CreateObjects</c>, for a restore over objects that exist: the list of the objects is nil and
    ///   these objects, in the order the save added them (they stay of the caller: an error does not free them)
    /// </summary>
    procedure UseObjects(const AObjects: TArray<TObject>);
    /// <summary>The number of entries of the list of the objects, the nil at index 0 included (0 before CreateObjects)</summary>
    function ObjectCount: Integer;
    /// <summary>An object of the list by its index (index 0 is nil)</summary>
    function ObjectAt(const AIndex: Integer): TObject;
  end;

  /// <summary>
  ///   What a save game asks of the classes of its objects (idClass::GetClassname, the CallSave_r and CallRestore_r of
  ///   the type, idClass::GetClass( name )->CreateInstance, and the regeneration of an entity after a restore)
  /// </summary>
  ID3SaveClasses = interface
    ['{F05A3D72-91C4-4B8E-A6D3-2E7B4C19580A}']
    /// <summary>idClass::GetClassname of an object of the save</summary>
    function GetClassname(const AObject: TObject): AnsiString;
    /// <summary>Whether every class of the object has its Save and Restore (a save of it would not fail)</summary>
    function CanSave(const AObject: TObject): Boolean;
    /// <summary>idSaveGame::CallSave_r: the Save of every class of the object, from the first one down</summary>
    procedure SaveObject(const AObject: TObject; const ASave: ID3SaveGame);
    /// <summary>idRestoreGame::CallRestore_r</summary>
    procedure RestoreObject(const AObject: TObject; const ARestore: ID3RestoreGame);
    /// <summary>A new object of the class of that name; nil for a class that is not declared</summary>
    function CreateInstance(const AClassName: AnsiString): TObject;
    /// <summary>The <c>UpdateVisuals</c> and <c>Present</c> of an entity after a restore; nothing for another object</summary>
    procedure Regenerate(const AObject: TObject);
  end;

  /// <summary>
  ///   What the save writes before the objects and reads back before them: the sound commands of the sound world and
  ///   the trace models of the clip models (idSaveGame::WriteSoundCommands, idClipModel::SaveTraceModels)
  /// </summary>
  ID3SaveSharedState = interface
    ['{A7C3519E-2D84-4F61-B09A-6E5F8D13C274}']
    /// <summary>Writes the state (Close)</summary>
    procedure Save(const ASave: ID3SaveGame);
    /// <summary>Reads it back (RestoreObjects)</summary>
    procedure Restore(const ARestore: ID3RestoreGame);
  end;

  /// <summary>gameLocal.DPrintf for the debug lines of a save; nil prints nothing</summary>
  TD3SaveDebugPrint = reference to procedure(const AText: AnsiString);
  /// <summary>declManager->FindMaterial of a restore (the material of a contact); nil gives no material</summary>
  TD3SaveMaterialFinder = reference to function(const AName: AnsiString): TCollisionMaterial;

implementation

end.
