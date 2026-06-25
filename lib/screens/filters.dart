import 'package:flutter/material.dart';
import 'filtered_results_screen.dart';

class FiltersScreen extends StatefulWidget {
  final String category;
  
  const FiltersScreen({super.key, required this.category});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  String? selectedGenre;
  String? selectedCountry;
  String? selectedYear;
  String? selectedLanguage;

  final List<String> genres = ['All','Action','Comedy', 'Drama', 'Horror', 'Romance', 'Thriller', 'Sci-Fi', 'Animation', 'Documentary', 'Fantasy', 'Mystery', 'Adventure'];
  final List<String> countries = ['All','United States', 'India', 'United Kingdom', 'Canada', 'Australia', 'Japan', 'South Korea', 'China', 'France', 'Germany', 'Italy', 'Spain'];
  final List<String> years = ['All','2026', '2025', '2024', '2023', '2022', '2021', '2020','2010s','2000s','1990s','1980s', 'Older'];
  final List<String> languages = ['English Dub', 'Hindi Dub', 'Tamil Dub', 'German Dub', 'French Dub'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterSection('Genre', genres, selectedGenre, (value) {
              setState(() {
                selectedGenre = value;
              });
            }),
            const SizedBox(height: 24),
            _buildFilterSection('Country', countries, selectedCountry, (value) {
              setState(() {
                selectedCountry = value;
              });
            }),
            const SizedBox(height: 24),
            _buildFilterSection('Release Year', years, selectedYear, (value) {
              setState(() {
                selectedYear = value;
              });
            }),
            const SizedBox(height: 24),
            _buildFilterSection('Language', languages, selectedLanguage, (value) {
              setState(() {
                selectedLanguage = value;
              });
            }),
            const SizedBox(height: 32),
            _buildApplyButton(),
            const SizedBox(height: 16),
            _buildResetButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection(String title, List<String> options, String? selectedValue, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValue == option;
            return FilterChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (selected) {
                onChanged(selected ? option : null);
              },
              backgroundColor: Colors.grey.shade200,
              selectedColor: Colors.red.shade800,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              checkmarkColor: Colors.white,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildApplyButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => FilteredResultsScreen(
                category: widget.category,
                genre: selectedGenre,
                country: selectedCountry,
                year: selectedYear,
                language: selectedLanguage,
              ),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.shade800,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'Apply Filters',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildResetButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            selectedGenre = null;
            selectedCountry = null;
            selectedYear = null;
            selectedLanguage = null;
          });
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade800,
          side: BorderSide(color: Colors.red.shade800),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'Reset Filters',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}