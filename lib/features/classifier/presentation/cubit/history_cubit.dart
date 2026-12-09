import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/usecases/history_usecases.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.entries = const [],
    this.loading = false,
    this.failure,
  });
  final List<HistoryEntry> entries;
  final bool loading;
  final Failure? failure;

  HistoryState copyWith({
    List<HistoryEntry>? entries,
    bool? loading,
    Failure? failure,
  }) => HistoryState(
    entries: entries ?? this.entries,
    loading: loading ?? this.loading,
    failure: failure,
  );

  @override
  List<Object?> get props => [entries, loading, failure?.kind];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit({
    required GetHistory getHistory,
    required SaveToHistory saveToHistory,
    required DeleteHistoryEntry deleteEntry,
    required ClearHistory clearHistory,
  }) : _get = getHistory,
       _save = saveToHistory,
       _delete = deleteEntry,
       _clear = clearHistory,
       super(const HistoryState());

  final GetHistory _get;
  final SaveToHistory _save;
  final DeleteHistoryEntry _delete;
  final ClearHistory _clear;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final r = await _get();
    emit(
      r.fold(
        (list) => HistoryState(entries: list),
        (f) => state.copyWith(loading: false, failure: f),
      ),
    );
  }

  /// Removes optimistically; returns the entry so the UI can offer undo.
  Future<HistoryEntry?> delete(String id) async {
    final i = state.entries.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final removed = state.entries[i];
    emit(state.copyWith(entries: [...state.entries]..removeAt(i)));
    final r = await _delete(id);
    if (r case Err(:final failure)) await _reloadWith(failure);
    return removed;
  }

  Future<void> restore(HistoryEntry entry) async {
    final r = await _save(entry);
    if (r case Err(:final failure)) return _reloadWith(failure);
    await load();
  }

  Future<void> clear() async {
    final r = await _clear();
    if (r case Err(:final failure)) return _reloadWith(failure);
    emit(const HistoryState());
  }

  Future<void> _reloadWith(Failure f) async {
    await load();
    emit(state.copyWith(failure: f));
  }
}
