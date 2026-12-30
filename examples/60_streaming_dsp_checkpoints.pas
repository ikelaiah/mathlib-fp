program StreamingDSPCheckpoints;

{ Pause a 48 kHz acquisition between blocks. The application tracks the
  input cursor and commits the emitted samples with the checkpoint. }
{$mode objfpc}{$H+}{$J-}

uses
  Classes, SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP,
  InterchangeLib.Models;

const
  Split = 2402;
  Total = 4801;

procedure Check(OK: Boolean; const Detail: string);
begin
  if not OK then raise Exception.Create(Detail);
end;

function Samples(First, Count: Integer): TDoubleArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Sin(2 * Pi * 1000 * (First + I) / 48000)
      + 0.25 * Cos(2 * Pi * 9000 * (First + I) / 48000);
end;

function NewFilter: TStreamingSOSFilter;
begin
  Result := TStreamingSOSFilter.Create(
    TDSPKit.DesignButterworthSOS(irLowPass, 4, 48000, 10000));
end;

function WritePrefix(Stream: TStream): TDoubleArray;
var
  Filter: TStreamingSOSFilter;
  Rate: TPolyphaseResampler;
begin
  Filter := NewFilter;
  Rate := TPolyphaseResampler.Create(2, 3);
  Result := Rate.ProcessBlock(Filter.ProcessBlock(Samples(0, Split)));
  Check(Length(Result) = 1602, 'Unexpected prefix length');
  { Do not flush between blocks. Save in the order the reader expects. }
  SaveStreamingSOS(Stream, Filter);
  SavePolyphaseResampler(Stream, Rate);
  WriteLn('Inputs before pause = ', Split, ', prefix outputs = ', Length(Result));
end;

function Resume(Stream: TStream): TDoubleArray;
var
  Filter: TStreamingSOSFilter;
  Rate: TPolyphaseResampler;
  OpenBlock, Tail: TDoubleArray;
begin
  Filter := LoadStreamingSOS(Stream, 14);
  Rate := LoadPolyphaseResampler(Stream, 48);
  Check(Stream.Position = Stream.Size, 'Unexpected extra objects');
  { Only generate the suffix. Both stages already have their history. }
  OpenBlock := Rate.ProcessBlock(Filter.ProcessBlock(Samples(Split, Total - Split)));
  Tail := Rate.Flush;
  Check((Length(OpenBlock) = 1599) and (Length(Tail) = 32), 'Unexpected suffix length');
  WriteLn('Resumed outputs = ', Length(OpenBlock), ', tail = ', Length(Tail));
  Result := Concat(OpenBlock, Tail);
end;

function Uninterrupted: TDoubleArray;
var
  Filter: TStreamingSOSFilter;
begin
  Filter := NewFilter;
  Result := TDSPKit.ResamplePolyphase(Filter.ProcessBlock(Samples(0, Total)), 2, 3);
end;

procedure Demonstrate;
var
  Stream: TMemoryStream;
  Prefix, Suffix, Joined, Expected: TDoubleArray;
begin
  Stream := TMemoryStream.Create;
  try
    Prefix := WritePrefix(Stream);
    WriteLn('Checkpoint bytes = ', Stream.Size);
    Stream.Position := 0;
    Suffix := Resume(Stream);
  finally
    Stream.Free;
  end;
  Joined := Concat(Prefix, Suffix);
  Expected := Uninterrupted;
  Check((Length(Joined) = 3233) and (Length(Expected) = Length(Joined)) and
    CompareMem(@Joined[0], @Expected[0], Length(Joined) * SizeOf(Double)),
    'Restart differs from uninterrupted processing');
  WriteLn('Before flush = ', Length(Joined) - 32, ', total = ', Length(Joined));
  WriteLn('Bitwise replay = exact');
end;

procedure WriteSamples(const Path: string; const Values: TDoubleArray);
var
  OutputFile: TFileStream;
begin
  OutputFile := TFileStream.Create(Path, fmCreate);
  try
    OutputFile.WriteBuffer(Values[0], Length(Values) * SizeOf(Double));
  finally
    OutputFile.Free;
  end;
end;

procedure RunFiles;
var
  Stream: TFileStream;
  Values: TDoubleArray;
begin
  if (ParamCount = 2) and (ParamStr(1) = '--control') then
  begin
    WriteSamples(ParamStr(2), Uninterrupted);
    Exit;
  end;
  Check((ParamCount = 3) and ((ParamStr(1) = '--write') or (ParamStr(1) = '--resume')),
    'Usage: --write STATE PREFIX | --resume STATE SUFFIX | --control WHOLE');
  Check(not SameText(ExpandFileName(ParamStr(2)), ExpandFileName(ParamStr(3))),
    'Use distinct state and sample files');
  if ParamStr(1) = '--write' then
    Stream := TFileStream.Create(ParamStr(2), fmCreate)
  else
    Stream := TFileStream.Create(ParamStr(2), fmOpenRead);
  try
    if ParamStr(1) = '--write' then Values := WritePrefix(Stream)
    else Values := Resume(Stream);
  finally
    Stream.Free;
  end;
  WriteSamples(ParamStr(3), Values);
end;

begin
  if ParamCount = 0 then Demonstrate else RunFiles;
  WriteLn('streaming DSP checkpoints: success');
end.
