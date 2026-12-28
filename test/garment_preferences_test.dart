import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/garment_preferences.dart';

void main(){
 test('legacy notes are preserved',(){
   final note=StyleNote.decode('Previous fitting notes');
   expect(note.notes,'Previous fitting notes');
   expect(note.preferences,isEmpty);
   expect(note.encode(),'Previous fitting notes');
 });
 test('preferences round trip and generate order instructions',(){
   const note=StyleNote('Customer fabric',{'collar':'stand','pockets':'both'});
   final saved=StyleNote.decode(note.encode());
   expect(saved.notes,'Customer fabric');
   expect(saved.preferences,note.preferences);
   expect(saved.summary(),'Collar: Stand collar · Pockets: Chest and side');
   expect(saved.summary('ps'),contains('ولاړه غاړه'));
   expect(saved.display(),contains('Customer fabric'));
 });
 test('clearing preferences keeps ordinary notes',(){
   final saved=StyleNote.decode(const StyleNote('Keep this',{'fit':'loose'}).encode());
   expect(StyleNote(saved.notes,{}).encode(),'Keep this');
 });
 test('invalid or future metadata is not silently discarded',(){
   const raw='Ordinary notes\n[DOT Tailor styles v1] {"future":"unknown"}';
   expect(StyleNote.decode(raw).notes,raw);
   expect(StyleNote.decode(raw).preferences,isEmpty);
 });
}
