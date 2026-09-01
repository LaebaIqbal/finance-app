import 'package:flutter/material.dart';
import '../models/spending.dart';
import '../models/spending_data.dart';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:async';

class SpendingScreen extends StatefulWidget {
  const SpendingScreen({super.key});

  @override
  State<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends State<SpendingScreen> {
  static const claudeApiKey = String.fromEnvironment('CLAUDE_API_KEY');

  DateTime selectedMonth = DateTime.now(); // Standard: heute

  String formatMonthYear(DateTime date){
    const months = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni','Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
    return "${months[date.month - 1]} ${date.year}"; //Hilfsfunktion für Monatsname
  }
  //Methoden für Pfeile rechts und linlks
  void previousMonth(){
    setState((){
      selectedMonth = DateTime (selectedMonth.year, selectedMonth.month -1);
    });
  }
  void nextMonth(){
    setState((){
      selectedMonth = DateTime (selectedMonth.year, selectedMonth.month +1);
    });
  }
//Filtert alle Ausgaben nach dem ausgewählten Monat & Jahr                                                                                      
    List<Spending> get spendingsForSelectedMonth => SpendingData.spendings.where((s) {                                                                     
          final spendingMonthKey = s.date.year * 12 + s.date.month;                                  
          final currentMonthKey = selectedMonth.year * 12 + selectedMonth.month;                     
  
          if (s.isRecurring) {
            if (currentMonthKey < spendingMonthKey) return false; 
            if (s.endDate != null) {                                                                 
              final endMonthKey = s.endDate!.year * 12 + s.endDate!.month;                           
              if (currentMonthKey > endMonthKey) return false;                                       
            }                                                                                        
            return true;
          } else {
            return currentMonthKey == spendingMonthKey;
          } }).toList();         

    double get totalRecurring =>                                                                     
        spendingsForSelectedMonth.where((s) => s.isRecurring).fold(0.0, (sum, item) => sum + item.amount);                                                                                           
                                                                                                     
    double get fixedBudgetPercentage =>                                                              
        monthlyBudget > 0 ? (totalRecurring / monthlyBudget) * 100 : 0;                                                                                                                               
                                                                                                                                                             
    double get totalSpent =>                                                                                                                               
        spendingsForSelectedMonth.fold(0.0, (sum, item) => sum + item.amount);                                                                             
                                                                                                                                                             
    double get monthlyBudget => SpendingData.getMonthlyBudget(selectedMonth);                                                                                                
    double get remainingBudget => monthlyBudget - totalSpent;                                                                                              
    double get progress => (totalSpent / monthlyBudget).clamp(0.0, 1.0);                                                                                   
                                                                                                                                                             
      // Kategorien-Summen für das Tortendiagramm (nur für den gewählten Monat)                                                                              
    Map<SpendingCategory, double> get categoryTotals {                                                                                                     
      final Map<SpendingCategory, double> map = {};                                                                                                        
      for (var spending in spendingsForSelectedMonth) {                                                                                                    
        map[spending.category] = (map[spending.category] ?? 0.0) + spending.amount;                                                                        
      }                                                                                                                                                    
      return map;                                                                                                                                          
    }       

  // Hilfsfunktion zur Datumsformatierung
  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return "$day.$month.${date.year}";
  }
   void _showEditBudgetDialog(BuildContext context) {
    final controller = TextEditingController(
      text: SpendingData.getMonthlyBudget(selectedMonth).toStringAsFixed(2),
    );
     showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
       ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Change monthly budget",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: "Monthly budget in €",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final newBudget = double.tryParse(
                    controller.text.replaceAll(",", "."),
                  );
                  if (newBudget != null) {
                    setState(() {
                      SpendingData.updateMonthlyBudget(selectedMonth, newBudget);
                    });
                  }
                  Navigator.pop(context);
                },
                child: const Text("Save changes", style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    );
   }
    //holt ein Bild per Kamera oder Galerie und gibt pfad aus
    Future<void> _pickReceiptImage(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: source);

    if (pickedFile == null) {
      // Nutzer hat abgebrochen 
      return;
    }
    
    

    debugPrint("Receipt image path: ${pickedFile.path}");
    final receiptData = await _analyzeReceiptWithClaude(pickedFile.path);
    if (receiptData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not read receipt. Please try again.")),
      );
      return;
    }
    openAddSpendingSheet(prefillData: receiptData);
  }
   // Schickt das Bon-Foto an die Claude API und loggt die rohe Antwort.
  Future<Map<String, dynamic>?> _analyzeReceiptWithClaude(String imagePath) async {
    try {
    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final uri = Uri.parse("https://api.anthropic.com/v1/messages");

    final headers = {
      "Content-Type": "application/json",
      "x-api-key": claudeApiKey,
      "anthropic-version": "2023-06-01",
    };

    final body = jsonEncode({
      "model": "claude-opus-5",
      "max_tokens": 1024,
      "messages": [
        {
          "role": "user",
          "content": [
            {
              "type": "image",
              "source": {
                "type": "base64",
                "media_type": "image/jpeg",
                "data": base64Image,
              },
            },
            {
              "type": "text",
              "text":
                  "Extract the total amount, merchant name, and a spending "
                  "category from this receipt. "
                  "The \"kategorie\" field must be EXACTLY one of these values "
                  "(pick the best match, use \"other\" if unsure): "
                  "food (restaurants, groceries, drinks), "
                  "shopping (retail, clothing, electronics), "
                  "leisure (entertainment, hobbies, travel), "
                  "subscriptions (recurring bills, memberships), "
                  "donations (charity), "
                  "transport (fuel, parking, public transit, tickets), "
                  "other (anything that doesn't fit above). "
                  "Respond with ONLY valid JSON, no markdown, no explanation: "
                  '{"betrag": number, "haendler": string, "kategorie": string, "datum": string}',
            },
          ],
        },
      ],
    });

    final response = await http
        .post(uri, headers: headers, body: body)
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      debugPrint("Claude API error (${response.statusCode}): ${response.body}");
      return null;
    }

    final outerJson = jsonDecode(response.body) as Map<String, dynamic>;
    final innerText = outerJson['content'][0]['text'] as String;
    final receiptData = jsonDecode(innerText) as Map<String, dynamic>;

    return receiptData;
    } on SocketException {
      debugPrint("Kein Internet oder Server nicht erreichbar");
      return null;
    } on TimeoutException {
      debugPrint("Anfrage hat zu lange gedauert");
      return null;
    } catch (e) {
      debugPrint("Unerwarteter Fehler beim Parsen: $e");
      return null;
    }
  }
   // Kleines Auswahl-Sheet: Kamera oder Galerie.
  void _showReceiptSourceChooser() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text("Take photo"),
                onTap: () {
                  Navigator.pop(context);
                  _pickReceiptImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text("Choose from gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _pickReceiptImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Hauptmenü: manuell eintragen vs. Bon scannen.
  void _showAddOptionsMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text("Add manually"),
                onTap: () {
                  Navigator.pop(context);
                  openAddSpendingSheet();
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: const Text("Scan receipt"),
                onTap: () {
                  Navigator.pop(context);
                  _showReceiptSourceChooser();
                },
              ),
            ],
          ),
        );
      },
    );
  }
  

  void openAddSpendingSheet({Spending? spendingToEdit, Map<String, dynamic>? prefillData}) {  
        final isEditing = spendingToEdit != null;      
        bool isRecurring = false;                  
        final nameController = TextEditingController(text: isEditing ? spendingToEdit.name : (prefillData?['haendler']?.toString() ?? ''),);                      
        final amountController = TextEditingController(text: isEditing ? spendingToEdit.amount.toString() : (prefillData?['betrag']?.toString() ?? ''),);

        // Standardmäßig ausgewählte Kategorie:                                                            
        SpendingCategory selectedCategory = isEditing ? spendingToEdit.category  : SpendingCategory.values.firstWhere(
            (cat) => cat.name == prefillData?['kategorie'],orElse: () => SpendingCategory.other,);         
        bool sRecurring = isEditing ? spendingToEdit.isRecurring : false;

      DateTime selectedDate =  isEditing ? spendingToEdit.date : (prefillData?['datum'] != null
        ? DateTime.tryParse(prefillData!['datum'].toString()) ?? DateTime.now() : DateTime.now());

        showModalBottomSheet(                                                
          context: context,                                                  
          isScrollControlled: true,                                          
          shape: const RoundedRectangleBorder(                               
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),   
          ),                                                                 
          builder: (context) {  
            return StatefulBuilder(                                                                              
            builder: (context, setModalState) {                                              
            return Padding(                                                  
              padding: EdgeInsets.only(                                      
                top: 20,                                                     
                left: 20,                                                    
                right: 20,                                                   
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,       
              ),                                                             
              child: Column(                                                 
                mainAxisSize: MainAxisSize.min,                              
                crossAxisAlignment: CrossAxisAlignment.stretch,              
                children: [                                                  
                  Text(                                                
                    isEditing ? "Edit spending" : "Add new spending",                                
                    textAlign: TextAlign.center,                             
                    style: TextStyle(                                        
                      fontSize: 18,                                          
                      fontWeight: FontWeight.bold,                           
                    ),                                                       
                  ),                                                         
                  const SizedBox(height: 16),   

                  TextField(                                                 
                    controller: nameController,                              
                    decoration: const InputDecoration(                       
                      labelText: "Description (e.g. Restaurant)",                
                      border: OutlineInputBorder(),                          
                    ),                                                       
                  ),                                                         
                  const SizedBox(height: 12),  

                  TextField(                                                 
                    controller: amountController,                            
                    keyboardType: const TextInputType.                       
  numberWithOptions(decimal: true),                                          
                    decoration: const InputDecoration(                       
                      labelText: "amount in €",                              
                      border: OutlineInputBorder(),                          
                    ),                                                       
                  ),                                                         
                  const SizedBox(height: 16), 

                  InkWell(
                    onTap: ()async{
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate:DateTime(2100),
                      );
                      if (picked!= null){
                        setModalState((){
                          selectedDate= picked;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: "Date",
                        border: OutlineInputBorder()),
                        child: Text(formatDate(selectedDate)),
                    ),
                    
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<SpendingCategory>(                                           
                        value: selectedCategory,                                                           
                        decoration: const InputDecoration(                                                 
                          labelText: "Category",                                                          
                          border: OutlineInputBorder(),                                                    
                        ),                                                                                 
                        items: SpendingCategory.values.map((cat) {                                         
                          return DropdownMenuItem(                                                         
                            value: cat,                                                                    
                            child: Text(cat.displayName),                                                  
                          );                                                                               
                        }).toList(),                                                                       
                        onChanged: (newValue) {                                                            
                          if (newValue != null) {                                                          
                            setModalState(() {                                                             
                              selectedCategory = newValue;                                                 
                            });                                                                            
                          }                                                                                
                        },                                                                                 
                      ),                                                                                   
                      const SizedBox(height: 16),

                  SwitchListTile(                                                                                        
                    contentPadding: EdgeInsets.zero,                                                                     
                    title: const Text("Fixed monthly expense"),                                                      
                    subtitle: const Text("E.g subscription, contract or rent"),                                               
                    value: isRecurring,                                                                                  
                    activeColor: Colors.deepPurple,                                                                      
                    onChanged: (val) {                                                                                   
                      setModalState(() {                                                                                 
                        isRecurring = val;                                                                               
                      });                                                                                                
                    },   
                  ),
                   const SizedBox(height: 16),

                  ElevatedButton(                                            
                    style: ElevatedButton.styleFrom(                         
                      backgroundColor: Colors.deepPurple,                    
                      foregroundColor: Colors.white,                         
                      padding: const EdgeInsets.symmetric(vertical: 14),     
                    ),                                                       
                    onPressed: () {                                          
                      final name = nameController.text.trim();               
                      final amount = double.tryParse(amountController.text.replaceAll(',', '.')) ?? 0.0;                                              
                                                                             
                      if (name.isNotEmpty && amount > 0) {                   
                        setState(() {  
                           if (isEditing) { 
                            final startMonthKey = spendingToEdit.date.year * 12 + spendingToEdit.date.month;               
                            final currentMonthKey = selectedMonth.year * 12 + selectedMonth.month;

                            if (spendingToEdit.isRecurring && currentMonthKey > startMonthKey) {
                              
                              spendingToEdit.endDate = DateTime(selectedMonth.year, selectedMonth.month - 1);
                              SpendingData.spendings.insert(
                                0,
                                Spending(
                                  name: name,
                                  amount: amount,
                                  date: selectedDate,
                                  category: selectedCategory,
                                  isRecurring: isRecurring,
                                ),
                              );
                            } else {                                                                                                                                             
                                //Bearbeiten                 
                                spendingToEdit.name = name;                                          
                                spendingToEdit.amount = amount;                                      
                                spendingToEdit.category = selectedCategory;    
                                spendingToEdit.date = selectedDate;                      
                                spendingToEdit.isRecurring = isRecurring; 
                            }                           
                              } else {                                                                       
                          SpendingData.spendings.insert(0,                      
                            Spending(                                        
                              name: name,                                    
                              amount: amount,                                
                              date: selectedDate, 
                              category: selectedCategory, 
                              isRecurring: isRecurring,                      
                            ),                                               
                          ); 
                          }  
                                                                       
                        });  
                                                                      
                        Navigator.pop(context);                              
                      }                                                      
                    },                                                       
                    child:Text(isEditing ? "Save changes" : "Add", style:                   
  TextStyle(fontSize: 16)),                                                  
                  ),                                                         
                ], 
                ),                                                          
              );                                                            
            },                                                              
            );
          },                                                                
        );                                                                   
      }                                                                      
          

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Monthly Spendings"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Monats-Umschalter ───                                                                                                              
                Row(                                                                                                                                         
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,                                                                                         
                  children: [                                                                                                                                
                    IconButton(                                                                                                                              
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18),                                                                                  
                      onPressed: previousMonth, // 1 Monat zurück                                                                                         
                    ),                                                                                                                                       
                    Text(                                                                                                                                    
                      formatMonthYear(selectedMonth),                                                                                                        
                      style: const TextStyle(                                                                                                                
                        fontSize: 18,                                                                                                                        
                        fontWeight: FontWeight.bold,                                                                                                         
                      ),                                                                                                                                     
                    ),                                                                                                                                       
                    IconButton(                                                                                                                              
                      icon: const Icon(Icons.arrow_forward_ios, size: 18),                                                                                   
                      onPressed: nextMonth, // 1 Monat vor                                                                                                
                    ),                                                                                                                                       
                  ],                                                                                                                                         
                ),                                                                                                                                           
                const SizedBox(height: 12),
            // ─── 1. Budget-Übersichtskarte ganz oben ───
            GestureDetector(
              onTap: ()=> _showEditBudgetDialog(context),
              child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.deepPurple, Colors.purpleAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Monthly Budget Left",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "€ ${remainingBudget.toStringAsFixed(2)}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Fortschrittsbalken
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Ausgegeben vs. Gesamtbudget
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Spent: € ${totalSpent.toStringAsFixed(2)}",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        "Total: € ${monthlyBudget.toStringAsFixed(2)}",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),

            const SizedBox(height: 24),

            Container(                                                                                 
                  padding: const EdgeInsets.all(20),                                                       
                  decoration: BoxDecoration(                                                               
                    color: Colors.white,                                                                   
                    borderRadius: BorderRadius.circular(20),                                               
                    boxShadow: [                                                                           
                      BoxShadow(                                                                           
                        color: Colors.black.withOpacity(0.04),                                             
                        blurRadius: 8,                                                                     
                        offset: const Offset(0, 2),                                                        
                      ),                                                                                   
                    ],                                                                                     
                  ),                                                                                       
                  child: Row(                                                                              
                    children: [                                                                            
                      // 1. Der runde Donut-Kreis mit Gesamtsumme in der Mitte                             
                      SizedBox(                                                                            
                        width: 110,                                                                        
                        height: 110,                                                                       
                        child: CustomPaint(                                                                
                          painter: PieChartPainter(                                                        
                            categoryTotals: categoryTotals,                                   
                            totalSpent: totalSpent,                                                        
                          ),                                                                               
                          child: Center(                                                                   
                            child: Column(                                                                 
                              mainAxisSize: MainAxisSize.min,                                              
                              children: [                                                                  
                                Text(                                                                      
                                  "€ ${totalSpent.toStringAsFixed(0)}",                                    
                                  style: const TextStyle(                                                  
                                    fontSize: 16,                                                          
                                    fontWeight: FontWeight.bold,                                           
                                  ),                                                                       
                                ),                                                                         
                                Text(                                                                      
                                  "Total",                                                                 
                                  style: TextStyle(                                                        
                                    fontSize: 11,                                                          
                                    color: Colors.grey[600],                                               
                                  ),                                                                       
                                ),                                                                         
                              ],                                                                           
                            ),                                                                             
                          ),                                                                               
                        ),                                                                                 
                      ),                                                                                   
                      const SizedBox(width: 20),                                                           
                                                                                                           
                      // 2. Legende: Farbpunkte mit Kategorie-Namen & Prozent                              
                      Expanded(                                                                            
                        child: Column(                                                                     
                          crossAxisAlignment: CrossAxisAlignment.start,                                    
                          children: categoryTotals.entries.map((entry) {                      
                            final percent = totalSpent > 0                                                 
                                ? (entry.value / totalSpent * 100).toStringAsFixed(0)                      
                                : "0";                                                                     
                            return Padding(                                                                
                              padding: const EdgeInsets.symmetric(vertical: 2.5),                          
                              child: Row(                                                                  
                                children: [                                                                
                                  Container(                                                               
                                    width: 8,                                                              
                                    height: 8,                                                             
                                    decoration: BoxDecoration(                                             
                                      color: entry.key.color,                                              
                                      shape: BoxShape.circle,                                              
                                    ),                                                                     
                                  ),                                                                       
                                  const SizedBox(width: 8),                                                
                                  Expanded(                                                                
                                    child: Text(                                                           
                                      entry.key.displayName,                                               
                                      style: const TextStyle(fontSize: 12),                                
                                      overflow: TextOverflow.ellipsis,                                     
                                    ),                                                                     
                                  ),                                                                       
                                  Text(                                                                    
                                    "$percent%",                                                           
                                    style: TextStyle(                                                      
                                      fontSize: 12,                                                        
                                      fontWeight: FontWeight.bold,                                         
                                      color: Colors.grey[700],                                             
                                    ),                                                                     
                                  ),                                                                       
                                ],                                                                         
                              ),                                                                           
                            );                                                                             
                          }).toList(),                                                                     
                        ),                                                                                 
                      ),                                                                                   
                    ],                                                                                     
                  ),                                                                                       
                ),     

                const SizedBox(height: 20),  

            // ─── 2. Überschrift ───
            const Text(
              "Your Spendings",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            // Liste der Ausgaben
            Expanded(
              child: ListView.builder(
                itemCount: spendingsForSelectedMonth.length,
                itemBuilder: (context, index) {                                                  
                      final spending = spendingsForSelectedMonth[index];                             
                                                                                                     
                      return Dismissible(                                                            
                        key: UniqueKey(),                                                            
                        direction: DismissDirection.endToStart, // Nach links wischen                
                        //  Roter Mülleimer-Hintergrund beim Wischen:                              
                        background: Container(                                                       
                          margin: const EdgeInsets.only(bottom: 12),                                 
                          padding: const EdgeInsets.symmetric(horizontal: 20),                       
                          decoration: BoxDecoration(                                                 
                            color: Colors.red.shade400,                                              
                            borderRadius: BorderRadius.circular(16),                                 
                          ),                                                                         
                          alignment: Alignment.centerRight,                                          
                          child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),    
                        ),                                                                           
                        //Löscht den Eintrag beim Wischen:                                       
                        onDismissed: (direction) {                                                   
                          setState(() {                                                              
                            final startMonthKey = spending.date.year * 12 + spending.date.month;                         
                            final currentMonthKey = selectedMonth.year * 12 + selectedMonth.month;                       
                                                                                                                                                           
                            if (spending.isRecurring && currentMonthKey > startMonthKey) {
                              // 1. Das Abo endet im Vormonat (bleibt in allen vergangenen Monaten erhalten!):           
                              spending.endDate = DateTime(selectedMonth.year, selectedMonth.month - 1);
                            } else {
                              // 2. Normale Einzelausgabe oder Löschen im Startmonat:
                              SpendingData.spendings.remove(spending);
        }                                 
                          });                                                                        
                        },                                                                           
                        // Antippen zum Bearbeiten:                                               
                        child: GestureDetector(                                                      
                          onTap: () => openAddSpendingSheet(spendingToEdit: spending),               
                          child: Container(                                                          
                            margin: const EdgeInsets.only(bottom: 12),                               
                            padding: const EdgeInsets.all(16),                                       
                            decoration: BoxDecoration(                                               
                              color: spending.isRecurring ? const Color(0xFFF1F5F9) : Colors.white,  
                              borderRadius: BorderRadius.circular(16),                               
                              border: spending.isRecurring ? Border.all(color: Colors.grey.shade300, 
  width: 1) : null,                                                                                  
                              boxShadow: [                                                           
                                BoxShadow(                                                           
                                  color: Colors.black.withOpacity(0.04),                             
                                  blurRadius: 8,                                                     
                                  offset: const Offset(0, 2),                                        
                                ),                                                                   
                              ],                                                                     
                            ),                                                                       
                            child: Row(                                                              
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,                     
                              children: [                                                            
                                Expanded(                                                            
                                  child: Column(                                                     
                                    crossAxisAlignment: CrossAxisAlignment.start,                    
                                    children: [                                                      
                                      Text(                                                          
                                        spending.name,                                               
                                        style: const TextStyle(                                      
                                          fontSize: 16,                                              
                                          fontWeight: FontWeight.bold,                               
                                        ),                                                           
                                      ),                                                             
                                      const SizedBox(height: 4),                                     
                                      Text(                                                          
                                        "${formatDate(spending.date)} • ${spending.category.         
  displayName}${spending.isRecurring ? ' • monthly' : ''}",                                          
                                        overflow: TextOverflow.ellipsis,                             
                                        style: TextStyle(                                            
                                          fontSize: 13,                                              
                                          color: Colors.grey[600],                                   
                                        ),                                                           
                                      ),                                                             
                                    ],                                                               
                                  ),                                                                 
                                ),                                                                   
                                const SizedBox(width: 8),                                            
                                Text(
                                  "- € ${spending.amount.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
              ),
            ),
          ],
        ),
      ),
    floatingActionButton: FloatingActionButton(                    
                backgroundColor: Colors.deepPurple,                          
                onPressed: _showAddOptionsMenu,
                child: const Icon(Icons.add, color: Colors.white),           
              ), 
    );
  }
}

class PieChartPainter extends CustomPainter {                                                          
      final Map<SpendingCategory, double> categoryTotals;                                                  
      final double totalSpent;                                                                             
                                                                                                           
      PieChartPainter({required this.categoryTotals, required this.totalSpent});                           
                                                                                                           
      @override                                                                                            
      void paint(Canvas canvas, Size size) {                                                               
        if (totalSpent <= 0) return;                                                                       
                                                                                                           
        final center = Offset(size.width / 2, size.height / 2);                                            
        final radius = min(size.width / 2, size.height / 2);                                               
        const strokeWidth = 16.0;                                                                          
                                                                                                           
        final paint = Paint()                                                                              
          ..style = PaintingStyle.stroke                                                                   
          ..strokeWidth = strokeWidth                                                                      
          ..strokeCap = StrokeCap.butt;                                                                    
                                                                                                           
        double startAngle = -pi / 2; // Oben bei 12 Uhr beginnen                                           
                                                                                                           
        for (var entry in categoryTotals.entries) {                                                        
          final sweepAngle = (entry.value / totalSpent) * 2 * pi;                                          
          paint.color = entry.key.color;                                                                   
          canvas.drawArc(                                                                                  
            Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),                             
            startAngle,
            sweepAngle,
            false,
            paint,
          );
          startAngle += sweepAngle;
        }
      }
  
      @override
      bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
    }
  