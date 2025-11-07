import 'package:flutter/material.dart';
import 'package:redux/redux.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:redux_thunk/redux_thunk.dart'; // 👈 Import Thunk
import 'package:redux_remote_devtools/redux_remote_devtools.dart'; // 👈 Import DevTools
import 'dart:math'; // 👈 Import để dùng số ngẫu nhiên

/// --------------------- STATE ---------------------
// Thêm 1 trường 'isLoading' để theo dõi side-effect
class CounterState {
  final int counter;
  final int totalTaps;
  final bool isLoading; // 👈 MỚI: Trạng thái đang tải

  const CounterState({
    required this.counter,
    required this.totalTaps,
    this.isLoading = false, // 👈 MỚI
  });

  factory CounterState.initial() =>
      const CounterState(counter: 0, totalTaps: 0, isLoading: false);

  CounterState copyWith({int? counter, int? totalTaps, bool? isLoading}) {
    return CounterState(
      counter: counter ?? this.counter,
      totalTaps: totalTaps ?? this.totalTaps,
      isLoading: isLoading ?? this.isLoading, // 👈 MỚI
    );
  }
}

/// --------------------- ACTIONS ---------------------
class IncrementAction {}

class DecrementAction {}

// --- Các Action MỚI cho Middleware ---

// 1. Action để GÁN một giá trị cụ thể
class SetCounterAction {
  final int newCounter;
  SetCounterAction(this.newCounter);
}

// 2. Action cho biết BẮT ĐẦU tải
class StartLoadingAction {}

// 3. Action cho biết KẾT THÚC tải
class StopLoadingAction {}

// 4. ThunkAction (Side-effect)
// Đây là một HÀM, không phải class, nó trả về 1 hàm khác
ThunkAction<CounterState> fetchRandomNumberAction() {
  // Hàm bên trong này sẽ được `thunkMiddleware` gọi
  return (Store<CounterState> store) async {
    // 1. Gửi action báo là đang tải
    store.dispatch(StartLoadingAction());

    try {
      // 2. GIẢ LẬP GỌI API (Side Effect)
      // Đợi 1 giây, sau đó tạo 1 số ngẫu nhiên 0-99
      final int randomNum = await Future.delayed(
        const Duration(seconds: 1),
        () => Random().nextInt(100),
      );

      // 3. Gửi action gán giá trị mới
      store.dispatch(SetCounterAction(randomNum));
    } catch (e) {
      // (Nên có xử lý lỗi ở đây)
    } finally {
      // 4. Luôn gửi action dừng tải, dù thành công hay thất bại
      store.dispatch(StopLoadingAction());
    }
  };
}

/// --------------------- REDUCER ---------------------
CounterState counterReducer(CounterState state, dynamic action) {
  if (action is IncrementAction) {
    return state.copyWith(
      counter: state.counter + 1,
      totalTaps: state.totalTaps + 1,
    );
  } else if (action is DecrementAction) {
    return state.copyWith(
      counter: state.counter - 1,
      totalTaps: state.totalTaps + 1,
    );
  }

  // --- Xử lý các Action MỚI ---
  if (action is SetCounterAction) {
    return state.copyWith(
      counter: action.newCounter, // Gán giá trị mới
      totalTaps: state.totalTaps + 1, // Vẫn tính là 1 lần "taps"
    );
  }
  if (action is StartLoadingAction) {
    return state.copyWith(isLoading: true); // Bật cờ isLoading
  }
  if (action is StopLoadingAction) {
    return state.copyWith(isLoading: false); // Tắt cờ isLoading
  }

  return state;
}

/// --------------------- MAIN ---------------------
late final Store<CounterState> store;

// 1. Tạo middleware cho devtools
final devToolsMiddleware = RemoteDevToolsMiddleware('localhost:8000');

void main() async {
  // 2. Khởi tạo Store với Middleware
  store = Store<CounterState>(
    counterReducer,
    initialState: CounterState.initial(),
    middleware: [
      thunkMiddleware,      // 👈 Middleware cho Side Effects
      devToolsMiddleware, // 👈 Middleware cho Time-Travel
    ],
  );

  // 3. Kết nối tới DevTools (nên có try-catch)
  try {
    await devToolsMiddleware.connect();
  } catch (e) {
    print("Không thể kết nối DevTools: $e");
  }

  runApp(const MyApp());
}

/// --------------------- APP ---------------------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreProvider<CounterState>(
      store: store,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Redux Counter Nâng Cao',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: const MyHomePage(),
      ),
    );
  }
}

/// --------------------- UI ---------------------

// Tách ViewModel để code sạch hơn
// Đây là ví dụ về cách dùng `converter` đúng nghĩa hơn
class _ViewModel {
  final int counter;
  final int totalTaps;
  final bool isLoading;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onLoadRandom;

  _ViewModel({
    required this.counter,
    required this.totalTaps,
    required this.isLoading,
    required this.onIncrement,
    required this.onDecrement,
    required this.onLoadRandom,
  });

  // Factory để tạo từ Store
  factory _ViewModel.fromStore(Store<CounterState> store) {
    return _ViewModel(
      counter: store.state.counter,
      totalTaps: store.state.totalTaps,
      isLoading: store.state.isLoading,
      onIncrement: () => store.dispatch(IncrementAction()),
      onDecrement: () => store.dispatch(DecrementAction()),
      onLoadRandom: () => store.dispatch(fetchRandomNumberAction()), // 👈 Dispatch Thunk
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Dùng ViewModel đã tạo
    return StoreConnector<CounterState, _ViewModel>(
      // converter chuyển Store thành ViewModel
      converter: (store) => _ViewModel.fromStore(store),

      // builder bây giờ dùng ViewModel, sạch sẽ hơn
      builder: (context, vm) {
        return Scaffold(
          appBar: AppBar(title: const Text('Counter Nâng Cao')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hiển thị vòng xoay nếu đang tải
                if (vm.isLoading)
                  const CircularProgressIndicator() // 👈 MỚI
                else
                  Text(
                    '${vm.counter}',
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  'Số lần bấm: ${vm.totalTaps}',
                  style: const TextStyle(fontSize: 20, color: Colors.grey),
                ),
                const SizedBox(height: 40),
                
                // Nút mới để tải dữ liệu
                ElevatedButton(
                  onPressed: vm.isLoading ? null : vm.onLoadRandom, // 👈 MỚI
                  child: const Text('Tải số ngẫu nhiên (Thunk)'),
                ),
              ],
            ),
          ),
          floatingActionButton: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FloatingActionButton(
                heroTag: 'add',
                // Tắt nút khi đang tải
                onPressed: vm.isLoading ? null : vm.onIncrement,
                child: const Icon(Icons.add),
              ),
              const SizedBox(width: 10),
              FloatingActionButton(
                heroTag: 'remove',
                // Tắt nút khi đang tải
                onPressed: vm.isLoading ? null : vm.onDecrement,
                child: const Icon(Icons.remove),
              ),
            ],
          ),
        );
      },
    );
  }
}