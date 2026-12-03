package de.hft.shopping;

import java.util.List;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/shopping-list")
public class ShoppingListController {

	private final ShoppingItemRepository repository;

	public ShoppingListController(ShoppingItemRepository repository) {
		this.repository = repository;
	}

	@GetMapping
	public List<ShoppingItem> listItems() {
		return repository.findAll();
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	public ShoppingItem createItem(@Valid @RequestBody ShoppingItem item) {
		if (repository.existsById(item.getName())) {
			throw new ResponseStatusException(HttpStatus.CONFLICT, "Item already exists");
		}
		return repository.save(item);
	}

	@GetMapping("/{name}")
	public ShoppingItem getItem(@PathVariable String name) {
		return repository.findById(name)
				.orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Item not found"));
	}

	@PutMapping("/{name}")
	public ShoppingItem updateItem(@PathVariable String name, @Valid @RequestBody ShoppingItem item) {
		if (!repository.existsById(name)) {
			throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Item not found");
		}
		if (!item.getName().equals(name)) {
			throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_CONTENT, "Item name must match the path");
		}
		return repository.save(item);
	}

	@DeleteMapping("/{name}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void deleteItem(@PathVariable String name) {
		if (!repository.existsById(name)) {
			throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Item not found");
		}
		repository.deleteById(name);
	}
}
