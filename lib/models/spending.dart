import 'package:flutter/material.dart';

class Spending {
    String name;
    double amount;
    DateTime date;
    SpendingCategory category;
    bool isRecurring;
    DateTime? endDate;


    Spending({
        required this.name,
        required this.amount,
        required this.date,
        this.category = SpendingCategory.other,
        this.isRecurring = false,
        this.endDate,
    });

    // Wandelt eine Ausgabe in eine Map um, damit Hive sie speichern kann.
    Map<String, dynamic> toMap() {
        return {
            'name': name,
            'amount': amount,
            'date': date.toIso8601String(),
            'category': category.name,
            'isRecurring': isRecurring,
            'endDate': endDate?.toIso8601String(),
        };
    }

    // Baut aus einer gespeicherten Map wieder eine Ausgabe.
    factory Spending.fromMap(Map map) {
        return Spending(
            name: map['name'] as String,
            amount: (map['amount'] as num).toDouble(),
            date: DateTime.parse(map['date'] as String),
            category: SpendingCategory.values.firstWhere(
                (c) => c.name == map['category'],
                orElse: () => SpendingCategory.other,
            ),
            isRecurring: map['isRecurring'] as bool? ?? false,
            endDate: map['endDate'] == null ? null : DateTime.parse(map['endDate'] as String),
        );
    }
}

enum SpendingCategory{
    food,
    shopping,
    leisure,
    subscriptions, 
    donations,
    transport,
    other;

    String get displayName {
        switch (this) {
        case SpendingCategory.food:
            return 'Food & Drink';
        case SpendingCategory.shopping:
            return 'Shopping';
        case SpendingCategory.leisure:
            return 'Leisure';
        case SpendingCategory.subscriptions:
            return 'Subscriptions & Bills';
        case SpendingCategory.donations:
            return 'Donations';
        case SpendingCategory.transport:
            return 'Transport';
        case SpendingCategory.other:
            return 'Other';
        }
        }
        IconData get icon {
        switch (this) {
          case SpendingCategory.food:
            return Icons.restaurant;
          case SpendingCategory.shopping:
            return Icons.shopping_bag_outlined;
          case SpendingCategory.leisure:
            return Icons.movie_outlined;
          case SpendingCategory.subscriptions:
            return Icons.receipt_long_outlined;
          case SpendingCategory.donations:
            return Icons.volunteer_activism_outlined;
          case SpendingCategory.transport:
            return Icons.directions_bus_outlined;
          case SpendingCategory.other:
            return Icons.category_outlined;
        }
        }
        Color get color {                                                                                    
        switch (this) {                                                                                    
          case SpendingCategory.food:                                                                      
            return const Color(0xFFF59E0B); // Warm Orange                                                 
          case SpendingCategory.shopping:                                                                  
            return const Color(0xFFEC4899); // Rose Pink                                                   
          case SpendingCategory.leisure:                                                                   
            return const Color(0xFF8B5CF6); // Purple                                                      
          case SpendingCategory.subscriptions:                                                             
            return const Color(0xFF3B82F6); // Blue                                                        
          case SpendingCategory.donations:                                                                 
            return const Color(0xFFEF4444); // Red  
          case SpendingCategory.transport:                                                                     
            return const Color(0xFF14B8A6); // Teal                                                         
          case SpendingCategory.other:                                                                     
            return const Color(0xFF64748B); // Slate Grey                                                  
        } 
    }

}

      




