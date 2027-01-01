// Accounts: total balance split into sectors.
import 'package:app/Screens/Money/savings_screen.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/core/services/storage_service.dart';

// This widget shows the accounts screen.
class Account extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  Account({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  // This function creates the state of this widget.
  @override
  State<Account> createState() => _AccountState();
}

// This class manages balances and sectors.
class _AccountState extends State<Account> {
  double totalBalance = 1000;

  List<Map<String, dynamic>> transactions = [];

  static const String box_name = 'account_data';

  // This function loads account data when the screen opens.
  @override
  void initState() {
    super.initState();
    loadData();
  }

  // This function saves the balance and sectors.
  Future<void> saveData() async {
    await StorageService.write(box_name, {
      "balance": totalBalance,
      "transactions": transactions,
    });
  }

  // This function loads the saved balance and sectors.
  Future<void> loadData() async {
    try {
      Map<String, dynamic> data = await StorageService.readMap(box_name);

      if (data.isEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final legacy = await StorageService.readLegacyPath(
          '${dir.path}/MyVault/account_data.txt',
        );
        if (legacy is Map && legacy.isNotEmpty) {
          data = Map<String, dynamic>.from(legacy);
          await StorageService.write(box_name, data);
        }
      }

      if (data.isNotEmpty) {
        setState(() {
          totalBalance = (data["balance"] ?? 0).toDouble();
          transactions = List<Map<String, dynamic>>.from(
            data["transactions"] ?? [],
          );
        });
      }
    } catch (e) {
      print("Error loading data: $e");
    }
  }

  // This function removes money from a sector and the total balance.
  void deductMoney(int index, double amount) {
    setState(() {
      transactions[index]["money_available"] -= amount;
      totalBalance -= amount;
    });

    saveData();
  }

  // This function opens a popup to deduct money from a chosen sector.
  void showGlobalDeductionDialog() {
    if (transactions.isEmpty) return;

    String selectedSector = transactions[0]["sector"];
    TextEditingController amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Deduct Money"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: selectedSector,
              items: transactions
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item["sector"],
                      child: Text(item["sector"]),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                selectedSector = value!;
              },
              decoration: InputDecoration(labelText: "Select Sector"),
            ),
            SizedBox(height: 10),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Amount"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              double amount = double.tryParse(amountController.text) ?? 0;

              int index = transactions.indexWhere(
                (item) => item["sector"] == selectedSector,
              );

              if (index != -1 &&
                  transactions[index]["money_available"] >= amount) {
                setState(() {
                  transactions[index]["money_available"] -= amount;
                  totalBalance -= amount;
                });

                saveData();
              }

              Navigator.pop(context);
            },
            child: Text("Confirm"),
          ),
        ],
      ),
    );
  }

  // This function opens a popup to add or edit a sector.
  void showSectorDialog({int? index}) {
    TextEditingController nameController = TextEditingController();
    TextEditingController percentController = TextEditingController();

    if (index != null) {
      nameController.text = transactions[index]["sector"];
      percentController.text = transactions[index]["percent"].toString();
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(index == null ? "Add Sector" : "Edit Sector"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: "Sector Name"),
            ),
            TextField(
              controller: percentController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Percent"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              String name = nameController.text;
              double percent = double.tryParse(percentController.text) ?? 0;

              double money = totalBalance * percent / 100;

              setState(() {
                if (index == null) {
                  transactions.add({
                    "sector": name,
                    "percent": percent,
                    "money_available": money,
                  });
                } else {
                  transactions[index] = {
                    "sector": name,
                    "percent": percent,
                    "money_available": money,
                  };
                }
              });

              saveData();
              Navigator.pop(context);
            },
            child: Text("Save"),
          ),
        ],
      ),
    );
  }

  // This function opens a popup with a sector's name and percentage.
  void addmoneytobudget({int? index}) {
    TextEditingController nameController = TextEditingController();
    TextEditingController percentController = TextEditingController();

    if (index != null) {
      nameController.text = transactions[index]["sector"];
      percentController.text = transactions[index]["percent"].toString();
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(index == null ? "Add Sector" : "Edit Sector"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: "Sector Name"),
            ),
            TextField(
              controller: percentController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Percent"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              String name = nameController.text;
              double percent = double.tryParse(percentController.text) ?? 0;

              double money = totalBalance * percent / 100;

              setState(() {
                if (index == null) {
                  transactions.add({
                    "sector": name,
                    "percent": percent,
                    "money_available": money,
                  });
                } else {
                  transactions[index] = {
                    "sector": name,
                    "percent": percent,
                    "money_available": money,
                  };
                }
              });

              saveData();
              Navigator.pop(context);
            },
            child: Text("Save"),
          ),
        ],
      ),
    );
  }

  // This function deletes a sector.
  void removeSector(int index) {
    setState(() {
      transactions.removeAt(index);
    });
    saveData();
  }

  // This function adds or removes money across sectors by percentage.
  void distributeMoney(int new_money, bool isAddMoney) {
    if (isAddMoney) {
      totalBalance += new_money;
      for (var item in transactions) {
        double percent = (item["percent"] ?? 0).toDouble();
        item["money_available"] += new_money * percent / 100;
      }
    } else {
      totalBalance -= new_money;
      for (var item in transactions) {
        double percent = (item["percent"] ?? 0).toDouble();
        item["money_available"] -= new_money * percent / 100;
      }
    }
  }

  // This function opens a popup to change the total balance.
  void editTotalBalance() {
    TextEditingController new_amount = TextEditingController();
    bool isAddMode = true;

    showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text("Set Balance"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Current Money: $totalBalance"),
                  TextField(
                    controller: new_amount,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: "${totalBalance / 10}",
                    ),
                  ),

                  SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Deduct"),

                      Switch(
                        value: isAddMode,
                        onChanged: (value) {
                          setStateDialog(() {
                            isAddMode = value;
                          });
                        },
                      ),

                      Text("Add"),
                    ],
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    int amount = int.tryParse(new_amount.text) ?? 0;

                    setState(() {
                      distributeMoney(amount, isAddMode);
                    });

                    saveData();
                    Navigator.pop(context);
                  },
                  child: Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: showGlobalDeductionDialog,
        backgroundColor: Color.fromARGB(255, 225, 95, 86),
        child: Icon(Icons.remove, size: 20),
      ),
      body: Container(
        margin: EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: [
                    Color.fromARGB(255, 59, 159, 182),
                    Color.fromARGB(255, 59, 159, 182),
                  ],

                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            "Account",
                            style: TextStyle(
                              fontSize: 20,
                              color: widget.themeMode == ThemeMode.dark
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(
                            Icons.account_balance,
                            color: widget.themeMode == ThemeMode.dark
                                ? Colors.black
                                : Colors.white,
                          ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        "Balance",
                        style: TextStyle(
                          color: widget.themeMode == ThemeMode.dark
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            "₹ ${totalBalance.toStringAsFixed(2)}",
                            style: TextStyle(
                              fontSize: 20,
                              color: widget.themeMode == ThemeMode.dark
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                          IconButton(
                            onPressed: () => editTotalBalance(),
                            icon: Icon(
                              Icons.arrow_right_outlined,
                              color: widget.themeMode == ThemeMode.dark
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: showSectorDialog,
                  child: Container(
                    alignment: Alignment.center,
                    width: 120,
                    padding: EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      border: Border.all(width: 2, color: scheme.outline),
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Add Sector"),
                        SizedBox(width: 2),
                        Icon(Icons.add_circle_sharp),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SavingsScreen()),
                    );
                  },
                  child: Container(
                    alignment: Alignment.center,
                    width: 100,
                    padding: EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      border: Border.all(width: 2, color: scheme.outline),
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),

                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Text("Savings"), Icon(Icons.arrow_right)],
                    ),
                  ),
                ),
              ],
            ),
            Divider(),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.all(5),
                itemCount: transactions
                    .where((item) => item["sector"] != "Savings")
                    .length,
                itemBuilder: (context, index) {
                  final item = transactions[index];
                  double amount = (item["money_available"] ?? 0).toDouble();
                  return Container(
                    margin: EdgeInsets.only(bottom: 15),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  item["sector"].toString().toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                SizedBox(width: 5),
                                Text(
                                  "${item["percent"]}%",
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  "₹${amount.toStringAsFixed(0)}",
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: amount < 0
                                        ? scheme.error
                                        : scheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.edit, size: 20),
                                      onPressed: () =>
                                          showSectorDialog(index: index),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.delete, size: 20),

                                      onPressed: () => removeSector(index),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
