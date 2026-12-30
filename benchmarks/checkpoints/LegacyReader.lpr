program LegacyReader;
{$mode objfpc}{$H+}{$J-}

uses
  Classes, SysUtils, InterchangeLib.Models;

var
  Source, Dest: TMemoryStream;

procedure RejectNewKind(Offset: Int64);
begin
  Source.Position := Offset;
  try
    LoadCubicSpline(Source);
    raise Exception.Create('Legacy reader accepted a checkpoint');
  except
    on E: EModelInterchangeError do
      if (Pos('object kind', E.Message) = 0) or (Source.Position <> Offset + 24) then
        raise;
  end;
end;

begin
  Source := TMemoryStream.Create;
  Dest := TMemoryStream.Create;
  try
    Source.LoadFromFile(ParamStr(1));
    SaveCubicSpline(Dest, LoadCubicSpline(Source));
    SaveStreamingFIR(Dest, LoadStreamingFIR(Source));
    SaveStandardization(Dest, LoadStandardization(Source));
    SaveScalarKalman(Dest, LoadScalarKalman(Source));
    SaveGLMPrediction(Dest, LoadGLMPrediction(Source));
    SavePLSPrediction(Dest, LoadPLSPrediction(Source));
    if (Source.Position <> 449) or (Dest.Size <> 449) or
       not CompareMem(Source.Memory, Dest.Memory, Dest.Size) then
      raise Exception.Create('Legacy re-encoding changed');
    RejectNewKind(Dest.Size);
    RejectNewKind(Dest.Size + 144);
    WriteLn('2.23 reader preserved kinds 1-6 and rejected kinds 7-8');
  finally
    Dest.Free;
    Source.Free;
  end;
end.
