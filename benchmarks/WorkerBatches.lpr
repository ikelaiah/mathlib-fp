program WorkerBatches;

{$mode objfpc}{$H+}{$J-}
{$ifndef MFP_DENSE_AVX2}{$fatal Native AVX2 build required}{$endif}

uses
  {$ifdef windows}Windows,{$else}cthreads, BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  {$ifdef STUDY_TEAM}WorkerStudyTeam,{$endif} SimdDoublePrototype;

{$i SimdDoubleCommon.inc}

type
  {$ifdef STUDY_TEAM}TTeam = TStudyTeam;{$else}TTeam = TDenseDoubleTeam;{$endif}
  TCase = record
    A, B, C, Ref: TMatrix;
  end;

const
  Counts: array[0..7] of Integer = (0, 1, 2, 4, 8, 2, 4, 8);
  Lengths: array[0..2] of Integer = (1, 8, 64);

procedure Measure(M, K, N, Run: Integer);
var
  Cases: array[0..63] of TCase;
  Times: array[0..7] of Double;
  I, L, Batch, Slot, Kind, Sample: Integer;
  Start, Stop: Int64;
  Team: TTeam;
begin
  for I := 0 to High(Cases) do
    with Cases[I] do
    begin
      A := TDenseDoubleMatrix.Zeros(M, K);
      B := TDenseDoubleMatrix.Zeros(K, N);
      C := TDenseDoubleMatrix.Zeros(M, N);
      Ref := TDenseDoubleMatrix.Zeros(M, N);
      Fill(A, B);
      B[0, 0] := I - 32;
      MultiplyInto(A, B, Ref);
    end;
  for L := 0 to High(Lengths) do
  begin
    Batch := Lengths[L];
    for Sample := 1 to 3 do
    begin
      for Slot := 0 to High(Counts) do
      begin
        Kind := (Slot + Sample * 3 + Run) mod Length(Counts);
        for I := 0 to Batch - 1 do
          FillChar(Cases[I].C.DataPointer^, M * N * SizeOf(Double), $FF);
        Team := nil;
        Start := Tick;
        if Kind >= 5 then Team := TTeam.Create(Counts[Kind]);
        try
          {$ifdef STUDY_TEAM}ActiveTeam := Team;{$endif}
          for I := 0 to Batch - 1 do
            with Cases[I] do
              if Kind = 0 then MultiplyBlockedInto(A, B, C)
              {$ifndef STUDY_TEAM}
              else if Assigned(Team) then Team.MultiplyInto(A, B, C)
              {$endif}
              else MultiplyParallelInto(A, B, C, Counts[Kind]);
        finally
          {$ifdef STUDY_TEAM}ActiveTeam := nil;{$endif}
          Team.Free;
        end;
        Stop := Tick;
        Times[Kind] := (Stop - Start) * 1000.0 / Frequency;
        for I := 0 to Batch - 1 do
          EqualBits(Cases[I].Ref, Cases[I].C, 'batch');
      end;
      Write(Run, ',', M, 'x', K, 'x', N, ',', Batch, ',', Sample);
      for Kind := 0 to High(Counts) do Write(',', Times[Kind]:0:6);
      WriteLn;
    end;
  end;
end;

procedure MeasureHeap;
var
  I: SizeInt;
  Before, During: PtrUInt;
  Team: TTeam;
begin
  for I := 5 to High(Counts) do
  begin
    Before := GetFPCHeapStatus.CurrHeapUsed;
    Team := TTeam.Create(Counts[I]);
    During := GetFPCHeapStatus.CurrHeapUsed;
    Team.Free;
    WriteLn('heap,', Counts[I], ',', Int64(During) - Int64(Before), ',',
      Int64(GetFPCHeapStatus.CurrHeapUsed) - Int64(Before));
  end;
end;

var
  Run: Integer;
begin
  {$ifdef windows}QueryPerformanceFrequency(Frequency);
  {$else}Frequency := 1000000000;{$endif}
  if not QuadAvailable then raise Exception.Create('Native AVX2 required');
  Run := StrToInt(ParamStr(1));
  if Run = 0 then MeasureHeap
  else
  begin
    Measure(127, 129, 65, Run);
    Measure(128, 128, 128, Run);
  end;
end.
